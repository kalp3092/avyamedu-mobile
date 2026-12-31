import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/cache_service.dart';
import '../../widgets/greeting_header.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/simple_bar_chart.dart';
import '../../widgets/area_line_chart.dart';
import '../../widgets/exploded_pie_chart.dart';
import '../../widgets/role_bottom_nav.dart';
import '../shared/notifications_screen.dart';
import '../shared/settings_screen.dart';
import 'teacher_homework_screen.dart';
import 'teacher_record_marks_screen.dart';
import 'teacher_schedule_screen.dart';
import '../../widgets/dashboard_drawer.dart';
import '../../widgets/account_switch_sheet.dart';
import '../../l10n/generated/app_localizations.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({Key? key}) : super(key: key);

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _StudentScore {
  final String name;
  final double score;
  const _StudentScore(this.name, this.score);
}

class _TeacherDashboardState extends State<TeacherDashboard> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  DateTime? _activeNowCachedAt;
  Map<String, String>? _activeNowTarget;
  final Map<String, ({DateTime at, int present, int absent})> _summaryCache = {};
  int _totalStudents = 0;
  int _pendingLeaveCount = 0;
  int _presentCount = 0;
  int _absentCount = 0;
  int _unreadCount = 0;
  double _attendanceRate = 0.0;
  bool _isLoadingStats = false;

  String _activeChart = 'performance'; // performance | attendance
  Timer? _chartTimer;

  // "Present Today" follows the teacher's live timetable: while a schedule
  // event is currently in session, it shows that class+subject's count; when
  // nothing is scheduled right now, it cycles through the teacher's known
  // class+subject pairs, swapping which one is displayed every 5 seconds.
  Timer? _presentTodayTimer;
  List<Map<String, String>> _assignmentPairs = [];
  int _rotationIndex = 0;
  String _presentCaption = '';

  String? _performerClass;
  String? _performerSubject;
  bool _isLoadingPerformers = false;
  List<_StudentScore> _topPerformers = [];
  List<_StudentScore> _bottomPerformers = [];

  // Sourced from this teacher's own real assignments — not a fixed list of
  // classes/subjects that may have nothing to do with what they actually teach.
  List<String> _classOptions = [];
  List<String> _subjectOptions = [];

  List<dynamic> _todayClasses = [];
  List<dynamic> _attendanceAlerts = [];
  List<dynamic> _weeklyAttendance = [];
  List<dynamic> _classSubjectPerformance = [];
  int _classPairIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    _classOptions = user?.assignedClasses ?? [];
    _subjectOptions = user?.subjects ?? [];
    _performerClass = _classOptions.isNotEmpty ? _classOptions.first : null;
    _performerSubject = _subjectOptions.isNotEmpty ? _subjectOptions.first : null;
    final cachedTeacherStats = CacheService.getJson('/teachers/stats');
    if (cachedTeacherStats != null) {
      _applyTeacherStats(cachedTeacherStats);
    }
    _fetchStats();
    _fetchTeacherStats();
    if (_performerClass != null && _performerSubject != null) _fetchPerformers();
    _chartTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() => _activeChart = _activeChart == 'performance' ? 'attendance' : 'performance');
    });
    _startPresentTodayRotation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _presentTodayTimer?.cancel();
      _presentTodayTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      _schedulePresentTodayTimer();
    }
  }

  void _schedulePresentTodayTimer() {
    _presentTodayTimer?.cancel();
    _presentTodayTimer = null;
    if (_assignmentPairs.length <= 1) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    _presentTodayTimer = Timer.periodic(const Duration(seconds: 15), (_) => _presentTodayTick());
  }

  Future<void> _startPresentTodayRotation() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/teacher-assignments/mine',
        freshFor: const Duration(minutes: 2),
      );
      if (res.statusCode == 200) {
        final rows = jsonDecode(res.body) as List;
        _assignmentPairs = rows
            .map((r) => {'class_key': r['class_key'].toString(), 'subject': r['subject'].toString()})
            .toList();
      }
    } catch (e) {
      print('Failed to load teacher assignment pairs: $e');
    }
    await _presentTodayTick();
    if (mounted) {
      _schedulePresentTodayTimer();
    }
  }

  Future<void> _presentTodayTick() async {
    if (!mounted) return;
    final life = WidgetsBinding.instance.lifecycleState;
    if (life != null && life != AppLifecycleState.resumed) return;
    final apiService = Provider.of<ApiService>(context, listen: false);
    final now = DateTime.now();

    Map<String, String>? target;
    if (_activeNowCachedAt != null && now.difference(_activeNowCachedAt!).inSeconds < 60) {
      target = _activeNowTarget;
    } else {
      try {
        final activeRes = await apiService.get('/schedules/active-now');
        if (activeRes.statusCode == 200) {
          final body = activeRes.body.trim();
          if (body.isNotEmpty && body != 'null') {
            final data = jsonDecode(body);
            if (data != null) {
              target = {'class_key': data['grade'].toString(), 'subject': data['subject'].toString()};
            }
          }
        }
      } catch (e) {
        // No active period right now — fall through to the rotation below.
      }
      _activeNowCachedAt = now;
      _activeNowTarget = target;
    }

    if (target == null && _assignmentPairs.isNotEmpty) {
      final idx = _rotationIndex % _assignmentPairs.length;
      _rotationIndex = idx + 1;
      target = _assignmentPairs[idx];
    }

    if (!mounted) return;
    final cacheKey = target != null ? '${target['class_key']}|${target['subject']}' : '__default__';
    final cached = _summaryCache[cacheKey];
    if (cached != null && now.difference(cached.at).inSeconds < 60) {
      setState(() {
        _presentCount = cached.present;
        _absentCount = cached.absent;
        _presentCaption = target != null ? AppLocalizations.of(context).teacherDashPresentCaption(target['class_key']!, target['subject']!) : '';
      });
      return;
    }

    try {
      final params = <String, String>{};
      if (target != null) {
        final parts = target['class_key']!.split('-');
        params['grade'] = parts[0];
        params['section'] = parts.length > 1 ? parts[1] : '';
        params['subject'] = target['subject']!;
      }
      final summaryRes = await apiService.get('/attendance/today-summary', params: params);
      if (!mounted) return;
      if (summaryRes.statusCode == 200) {
        final data = jsonDecode(summaryRes.body);
        final present = data['present'] ?? _presentCount;
        final absent = data['absent'] ?? _absentCount;
        _summaryCache[cacheKey] = (at: DateTime.now(), present: present, absent: absent);
        setState(() {
          _presentCount = present;
          _absentCount = absent;
          _presentCaption = target != null ? AppLocalizations.of(context).teacherDashPresentCaption(target['class_key']!, target['subject']!) : '';
        });
      }
    } catch (e) {
      print('Failed to load present-today summary: $e');
    }
  }

  String _formatTime(String isoString) {
    final dt = DateTime.parse(isoString).toLocal();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  void _applyTeacherStats(dynamic data) {
    if (data is! Map) return;
    _totalStudents = data['total_students'] ?? 0;
    _attendanceRate = ((data['attendance_rate'] ?? 0) as num).toDouble();
    _attendanceAlerts = ((data['attendance_warnings'] as List?) ?? []).map((w) {
      final rateNum = int.tryParse(w['rate'].toString().replaceAll('%', '')) ?? 0;
      final critical = rateNum < 60;
      return {
        'name': w['name'],
        'pct': w['rate'],
        'critical': critical,
        'color': critical ? AppConstants.error : AppConstants.amber,
      };
    }).toList();
    _weeklyAttendance = (data['weekly_attendance'] as List?) ?? [];
    _classSubjectPerformance = (data['class_subject_performance'] as List?) ?? [];
    _todayClasses = ((data['today_schedule'] as List?) ?? []).map((e) => {
          'time': _formatTime(e['start_time'].toString()),
          'grade': e['grade']?.toString() ?? '',
          'subject': e['subject']?.toString() ?? '',
          'room': e['room']?.toString() ?? '',
        }).toList();
  }

  Future<void> _fetchTeacherStats({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/teachers/stats',
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted) setState(() => _applyTeacherStats(cached));
        },
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        setState(() => _applyTeacherStats(data));
      }
    } catch (e) {
      print('Failed to load teacher stats: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chartTimer?.cancel();
    _presentTodayTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchStats({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      if (user?.id != null) {
        final leaveRes = await apiService.getCached(
          '/leave',
          params: {'user_id': user!.id, 'status': 'pending'},
          freshFor: const Duration(minutes: 2),
          forceRefresh: forceRefresh,
        );
        if (leaveRes.statusCode == 200 && mounted) {
          final List data = jsonDecode(leaveRes.body);
          setState(() => _pendingLeaveCount = data.length);
        }
      }

      final unreadRes = await apiService.getCached(
        '/notifications/unread-count',
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) setState(() => _unreadCount = cached['count'] ?? 0);
        },
      );
      if (unreadRes.statusCode == 200 && mounted) {
        final data = jsonDecode(unreadRes.body);
        setState(() => _unreadCount = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to load dashboard stats: $e');
    }

    if (mounted) setState(() => _isLoadingStats = false);
  }

  // Called after returning from NotificationsScreen so the bell's dot
  // reflects any reads made there.
  Future<void> _refreshUnreadCount() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final unreadRes = await apiService.get('/notifications/unread-count');
      if (unreadRes.statusCode == 200 && mounted) {
        final data = jsonDecode(unreadRes.body);
        setState(() => _unreadCount = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to refresh unread count: $e');
    }
  }

  Future<void> _fetchPerformers({bool forceRefresh = false}) async {
    if (_performerClass == null || _performerSubject == null) return;
    setState(() => _isLoadingPerformers = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final parts = _performerClass!.split('-');
      final response = await apiService.getCached(
        '/results',
        params: {
          'grade': parts[0],
          'section': parts.length > 1 ? parts[1] : '',
          'subject': _performerSubject!,
        },
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final Map<String, List<double>> scores = {};
        for (final r in data) {
          final name = r['student']?['full_name']?.toString();
          final pct = (r['percentage'] as num?)?.toDouble();
          if (name != null && pct != null) {
            scores.putIfAbsent(name, () => []).add(pct);
          }
        }

        if (scores.isNotEmpty) {
          final sorted = scores.entries
              .map((e) => _StudentScore(e.key, (e.value.reduce((a, b) => a + b) / e.value.length * 10).round() / 10))
              .toList()
            ..sort((a, b) => b.score.compareTo(a.score));

          setState(() {
            _topPerformers = sorted.take(3).toList();
            _bottomPerformers = sorted.reversed.take(3).toList();
          });
        }
      }
    } catch (e) {
      print('Failed to load performance rankings: $e');
    }
    if (mounted) setState(() => _isLoadingPerformers = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: DashboardDrawer(
        unreadNotificationsCount: _unreadCount,
        onNotificationsClosed: _refreshUnreadCount,
      ),
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final authProvider = Provider.of<AuthProvider>(context, listen: false);
            await Future.wait([
              authProvider.refreshProfile(),
              _fetchStats(forceRefresh: true),
              _fetchTeacherStats(forceRefresh: true),
              _fetchPerformers(forceRefresh: true),
            ]);
          },
          color: AppConstants.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GreetingHeader(
                  name: user?.fullName ?? l10n.settingsTeacherFallback,
                  roleLabel: l10n.settingsRoleTeacher,
                  avatarUrl: user?.avatar,
                  orgName: user?.orgName,
                  orgLogoUrl: user?.orgLogoUrl,
                  unreadCount: _unreadCount,
                  onBellTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                    if (mounted) _refreshUnreadCount();
                  },
                  onAvatarTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  onSwitchProfile: authProvider.linkedProfiles.isNotEmpty ? () => showAccountSwitchSheet(context) : null,
                  onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
                if (_isLoadingStats) ...[
                  const SizedBox(height: AppConstants.spaceSm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      minHeight: 2.5,
                      backgroundColor: AppConstants.outlineVariant,
                      valueColor: AlwaysStoppedAnimation<Color>(AppConstants.primary),
                    ),
                  ),
                ],
                const SizedBox(height: AppConstants.spaceLg),

                // Stats Bento Grid - matches TeacherDashboard.jsx exactly
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppConstants.spaceMd,
                  crossAxisSpacing: AppConstants.spaceMd,
                  childAspectRatio: 1.35,
                  children: [
                    StatCard(icon: Icons.groups, color: AppConstants.primary, value: '$_totalStudents', label: l10n.teacherDashTotalStudents),
                    StatCard(icon: Icons.check_circle, color: AppConstants.emerald, value: '$_presentCount', label: _presentCaption.isEmpty ? l10n.teacherDashPresentToday : l10n.teacherDashPresentTodayWithCaption(_presentCaption), onTap: () => Navigator.pushNamed(context, '/teacher/attendance')),
                    StatCard(icon: Icons.analytics, color: AppConstants.amber, value: '$_attendanceRate%', label: l10n.teacherDashAverageAttd, onTap: () => Navigator.pushNamed(context, '/teacher/attendance')),
                    StatCard(icon: Icons.sick, color: Colors.purple, value: '$_pendingLeaveCount', label: l10n.teacherDashLeaveRequests, onTap: () => Navigator.pushNamed(context, '/teacher/leave')),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceMd),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _quickActionChip(Icons.edit_note_rounded, l10n.teacherDashAssignHomework, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherHomeworkScreen()))),
                      const SizedBox(width: 8),
                      _quickActionChip(Icons.grading_rounded, l10n.teacherDashRecordMarks, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherRecordMarksScreen()))),
                      const SizedBox(width: 8),
                      _quickActionChip(Icons.calendar_month_rounded, l10n.academicHubLectureCalendar, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherScheduleScreen()))),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                // Consolidated Graphs Carousel
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _activeChart == 'performance' ? l10n.teacherDashClassPerformanceOverview : l10n.teacherDashWeeklyClassAttendance,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                            ),
                          ),
                          DropdownButton<String>(
                            value: _activeChart,
                            underline: const SizedBox(),
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.primary)),
                            onChanged: (v) => setState(() => _activeChart = v ?? _activeChart),
                            items: [
                              DropdownMenuItem(value: 'performance', child: Text(l10n.teacherDashAcademicsPerformance)),
                              DropdownMenuItem(value: 'attendance', child: Text(l10n.teacherDashWeeklyAttendance)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      if (_activeChart == 'performance') ...[
                        // Exploded pie chart: highest / average / lowest / pass-rate
                        // mirrors ExplodedPieChart.jsx in the web teacher dashboard.
                        Builder(builder: (ctx) {
                          final pair = _classSubjectPerformance.isNotEmpty
                              ? _classSubjectPerformance[_classPairIndex % _classSubjectPerformance.length]
                              : null;
                          if (pair == null || (pair['results_count'] ?? 0) == 0) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Column(children: [
                                if (pair != null) ...[
                                  Text(
                                    '${pair['class_key']} • ${pair['subject']}',
                                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.primary)),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Text(l10n.resultsNoRecordsYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                              ]),
                            );
                          }
                          return Column(
                            children: [
                              Text(
                                '${pair['class_key']} • ${pair['subject']}',
                                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.primary)),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: GestureDetector(
                                  onTap: _classSubjectPerformance.length > 1
                                      ? () => setState(() => _classPairIndex++)
                                      : null,
                                  child: ExplodedPieChart(
                                    size: 220,
                                    slices: [
                                      ExplodedSlice(name: l10n.teacherDashSliceHighest, value: ((pair['highest_score'] ?? 0) as num).toDouble(), color: const Color(0xFFF59E0B)),
                                      ExplodedSlice(name: l10n.teacherDashSliceAverage, value: ((pair['avg_score'] ?? 0) as num).toDouble(), color: const Color(0xFF06B6D4)),
                                      ExplodedSlice(name: l10n.teacherDashSliceLowest, value: ((pair['lowest_score'] ?? 0) as num).toDouble(), color: const Color(0xFFF43F5E)),
                                      ExplodedSlice(name: l10n.teacherDashSlicePassRate, value: ((pair['pass_rate'] ?? 0) as num).toDouble(), color: AppConstants.emerald),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ] else
                        // Weekly attendance as area line chart
                        _weeklyAttendance.isNotEmpty
                            ? AreaLineChart(
                                height: 130,
                                xLabels: _weeklyAttendance
                                    .where((e) => e['day'] != null)
                                    .map((e) => e['day'].toString())
                                    .toList(),
                                series: [
                                  AreaSeries(
                                    label: l10n.teacherDashWeeklyAttendance,
                                    color: AppConstants.emerald,
                                    filled: true,
                                    values: _weeklyAttendance
                                        .where((e) => e['rate'] != null)
                                        .map((e) => (e['rate'] as num).toDouble())
                                        .toList(),
                                  ),
                                ],
                                targetLine: 75,
                              )
                            : SimpleBarChart(
                                height: 130,
                                barColor: AppConstants.emerald,
                                highlightIndex: _weeklyAttendance.length - 1,
                                points: _weeklyAttendance
                                    .where((e) => e['day'] != null && e['rate'] != null)
                                    .map((e) => BarChartPoint(e['day'].toString(), (e['rate'] as num).toDouble()))
                                    .toList(),
                              ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                SectionHeader(title: l10n.teacherDashTodayScheduleHeader),
                const SizedBox(height: AppConstants.spaceSm),
                ..._todayClasses.map((cls) => ListItemCard(
                      leadingIcon: Icons.menu_book_rounded,
                      leadingColor: AppConstants.primary,
                      title: cls['subject']!,
                      subtitle: '${cls['time']} • ${cls['room']}',
                      trailing: StatusPill(label: cls['grade']!, color: AppConstants.secondary),
                    )),
                const SizedBox(height: AppConstants.spaceLg),

                // Student Performers
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.teacherDashStudentPerformers, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          if (_isLoadingPerformers) const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.primary)),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      if (_classOptions.isNotEmpty && _subjectOptions.isNotEmpty)
                        Row(
                          children: [
                            Expanded(child: _dropdownField(_performerClass, _classOptions, (v) {
                              setState(() => _performerClass = v);
                              _fetchPerformers();
                            })),
                            const SizedBox(width: 8),
                            Expanded(child: _dropdownField(_performerSubject, _subjectOptions, (v) {
                              setState(() => _performerSubject = v);
                              _fetchPerformers();
                            })),
                          ],
                        ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.trending_up, size: 13, color: AppConstants.emerald),
                          const SizedBox(width: 4),
                          Text(l10n.teacherDashTop3Students, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppConstants.emerald, letterSpacing: 0.4))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ..._topPerformers.asMap().entries.map((e) => _performerRow(e.key + 1, e.value, AppConstants.emerald)),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.trending_down, size: 13, color: Colors.pinkAccent),
                          const SizedBox(width: 4),
                          Text(l10n.teacherDashBottom3Students, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.pinkAccent, letterSpacing: 0.4))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ..._bottomPerformers.asMap().entries.map((e) => _performerRow(e.key + 1, e.value, Colors.pinkAccent)),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                SectionHeader(title: l10n.teacherDashLowAttendance),
                const SizedBox(height: AppConstants.spaceSm),
                ..._attendanceAlerts.map((alert) {
                      final isCritical = alert['critical'] == true;
                      final statusLabel = isCritical ? l10n.teacherDashStatusCritical : l10n.teacherDashStatusWarning;
                      return ListItemCard(
                        leadingIcon: Icons.warning_amber_rounded,
                        leadingColor: alert['color'] as Color,
                        title: alert['name'] as String,
                        subtitle: l10n.teacherDashOverallAttendance(alert['pct'].toString()),
                        trailing: StatusPill(label: statusLabel, color: alert['color'] as Color),
                      );
                    }),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const RoleBottomNav(active: NavTab.home),
    );
  }

  Widget _quickActionChip(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppConstants.primary, borderRadius: BorderRadius.circular(14)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white))),
          ],
        ),
      ),
    );
  }

  Widget _dropdownField(String? value, List<String> options, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppConstants.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
          items: options.map((o) => DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _performerRow(int rank, _StudentScore student, Color accent) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: accent.withOpacity(0.06), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(color: accent.withOpacity(0.15), shape: BoxShape.circle),
            child: Center(child: Text('$rank', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: accent))),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(student.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppConstants.onSurface))),
          ),
          Text('${student.score}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: accent))),
        ],
      ),
    );
  }
}
