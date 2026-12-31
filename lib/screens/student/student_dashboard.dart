import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/cache_service.dart';
import '../../utils/notification_l10n.dart';
import '../../widgets/absence_details_sheet.dart';
import '../../widgets/greeting_header.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/points_card.dart';
import '../../widgets/simple_bar_chart.dart';
import '../../widgets/donut_chart.dart';
import '../../widgets/area_line_chart.dart';
import '../../widgets/radar_chart.dart';
import '../../widgets/pie_chart_widget.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/dashboard_drawer.dart';
import '../shared/notifications_screen.dart';
import '../shared/settings_screen.dart';
import 'student_attendance_screen.dart';
import 'student_results_screen.dart';
import 'student_achievements_screen.dart';
import 'student_schedule_screen.dart';
import 'student_leave_request_screen.dart';
import '../../l10n/generated/app_localizations.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({Key? key}) : super(key: key);

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  double _attendancePct = 0;
  double _avgScore = 0;
  int _totalTests = 0;
  int _absentDistinctDays = 0;
  int _unreadCount = 0;
  bool _isLoading = false;

  List<Map<String, dynamic>> _todayAbsences = [];
  List<Map<String, dynamic>> _teacherRemarks = [];

  Map<String, dynamic> _attendancePoints = {'total_attendance_points': 0, 'current_streak': 0};
  Map<String, dynamic> _testPoints = {'total_test_points': 0, 'test_count': 0, 'breakdown': []};
  int _totalPoints = 0;

  List<Map<String, dynamic>> _performanceTrend = [];
  List<BarChartPoint> _weeklyAttendance = [];
  List<Map<String, dynamic>> _leaderboard = [];
  int? _classRank;
  int? _classSize;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Chart carousel: attendance → performance → radar → (back to attendance)
  static const _kCharts = ['attendance', 'performance', 'radar'];
  int _chartIndex = 0;
  String get _activeChart => _kCharts[_chartIndex % _kCharts.length];
  Timer? _chartTimer;
  StreamSubscription<RemoteMessage>? _attendancePushSub;

  // Derived from _performanceTrend grouped by subject for RadarChart.
  List<RadarPoint> get _subjectRadarPoints {
    final Map<String, List<double>> bySubject = {};
    for (final t in _performanceTrend) {
      final sub = t['subject']?.toString();
      if (sub == null || sub.isEmpty) continue;
      bySubject.putIfAbsent(sub, () => []).add((t['personal'] as num?)?.toDouble() ?? 0);
    }
    if (bySubject.isEmpty) {
      // Fall back: derive from _weeklyAttendance labels with subjectPerformance if available
      return [];
    }
    return bySubject.entries
        .map((e) => RadarPoint(e.key, e.value.reduce((a, b) => a + b) / e.value.length))
        .take(8)
        .toList();
  }

  // Derived from _testPoints.breakdown grouped by subject for PieChart.
  List<PieSlice> get _testPieSlices {
    final breakdown = (_testPoints['breakdown'] as List?) ?? [];
    final Map<String, List<double>> bySubject = {};
    for (final b in breakdown) {
      final sub = b['subject']?.toString();
      if (sub == null || sub.isEmpty) continue;
      bySubject.putIfAbsent(sub, () => []).add((b['percentage'] as num?)?.toDouble() ?? 0);
    }
    return bySubject.entries.map((e) => PieSlice(
          label: e.key,
          count: e.value.length,
          avgScore: e.value.reduce((a, b) => a + b) / e.value.length,
        )).toList();
  }

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.studentId != null) {
      final cachedStats = CacheService.getJson('/students/${user!.studentId}/stats');
      if (cachedStats != null) {
        _applyStatsData(cachedStats);
      }
      final cachedLb = CacheService.getJson('/students/leaderboard');
      if (cachedLb is List) {
        _applyLeaderboard(cachedLb);
      }
      final cachedUnread = CacheService.getJson('/notifications/unread-count');
      if (cachedUnread is Map) {
        _unreadCount = cachedUnread['count'] ?? 0;
      }
    }
    _fetchDashboardData();
    _fetchTodayAbsences(showOneTimePopup: true);
    _fetchTeacherRemarks();
    _chartTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) setState(() => _chartIndex++);
    });
    // Only live while this screen is mounted — attendance pop-ups are
    // specifically a home-screen thing, not shown from every other screen.
    _attendancePushSub = FirebaseMessaging.onMessage.listen((message) {
      if (!mounted) return;
      final type = message.data['type']?.toString();
      if (type == 'attendance') {
        _showAttendancePopup(message.notification?.title, message.notification?.body, message.data['status']?.toString());
        _fetchTodayAbsences(forceRefresh: true);
        _fetchDashboardData(forceRefresh: true);
      } else if (type == 'complaint') {
        _fetchTeacherRemarks(forceRefresh: true);
      }
    });
  }

  Future<void> _fetchTodayAbsences({bool showOneTimePopup = false, bool forceRefresh = false}) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;
    final today = DateTime.now();
    final todayStr = '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/attendance',
        params: {'student_id': user.id, 'date': todayStr},
        freshFor: Duration.zero,
        forceRefresh: forceRefresh,
      );
      if (res.statusCode != 200) return;
      final decoded = jsonDecode(res.body);
      if (decoded is! List) return;
      final absences = decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((r) => (r['status']?.toString().toLowerCase() ?? '') == 'absent')
          .toList();

      if (mounted) {
        setState(() => _todayAbsences = absences);
      }

      if (showOneTimePopup && absences.isNotEmpty) {
        final prefsKey = 'absent_popup_shown_${user.id}_$todayStr';
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getString(prefsKey) != todayStr) {
          await prefs.setString(prefsKey, todayStr);
          if (!mounted) return;
          final l10n = AppLocalizations.of(context);
          final details = absences.map((r) => '${r['subject'] ?? l10n.studentDashAbsenceDefaultSubject} (${l10n.settingsClassLabel('${r['grade'] ?? ''}-${r['section'] ?? ''}')})').join(', ');
          _showAttendancePopup(l10n.studentDashAbsenceAlertTitle, l10n.studentDashAbsenceMessage(details), 'absent');
        }
      }
    } catch (e) {
      print('Failed to check today\'s attendance: $e');
    }
  }

  Future<void> _fetchTeacherRemarks({bool forceRefresh = false}) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;
    final apiService = Provider.of<ApiService>(context, listen: false);
    final combined = <Map<String, dynamic>>[];

    try {
      final compRes = await apiService.getCached(
        '/attendance/complaints/my',
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
      );
      if (compRes.statusCode == 200) {
        final decoded = jsonDecode(compRes.body);
        if (decoded is List) {
          for (final item in decoded.whereType<Map>()) {
            combined.add({
              ...Map<String, dynamic>.from(item),
              'source': 'complaint',
            });
          }
        }
      }
    } catch (e) {
      print('Failed to load teacher complaints: $e');
    }

    try {
      final resRes = await apiService.getCached(
        '/results',
        params: {'student_id': user.id},
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
      );
      if (resRes.statusCode == 200) {
        final decoded = jsonDecode(resRes.body);
        if (decoded is List) {
          for (final item in decoded.whereType<Map>()) {
            final remark = item['remarks']?.toString().trim() ?? '';
            if (remark.isNotEmpty) {
              combined.add({
                'date': item['test_date']?.toString() ?? '',
                'subject': item['subject']?.toString() ?? '',
                'teacher_name': item['teacher_name']?.toString() ?? '',
                'complaint_type': item['test_title']?.toString() ?? '',
                'complaint_text': 'Custom: $remark',
                'source': 'result',
              });
            }
          }
        }
      }
    } catch (e) {
      print('Failed to load result remarks: $e');
    }

    combined.sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
    if (mounted) {
      setState(() => _teacherRemarks = combined);
    }
  }

  @override
  void dispose() {
    _chartTimer?.cancel();
    _attendancePushSub?.cancel();
    super.dispose();
  }

  void _showAttendancePopup(String? title, String? body, String? status) {
    final isPresent = status == 'present';
    final isLate = status == 'late';
    final color = isPresent ? AppConstants.emerald : (isLate ? AppConstants.amber : AppConstants.error);
    final icon = isPresent ? Icons.check_circle_rounded : (isLate ? Icons.schedule_rounded : Icons.cancel_rounded);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        Future.delayed(const Duration(seconds: 3), () {
          if (Navigator.of(dialogCtx).canPop()) Navigator.of(dialogCtx).pop();
        });
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 48),
                const SizedBox(height: AppConstants.spaceMd),
                Text(
                  title ?? AppLocalizations.of(context).studentDashAttendanceUpdatedTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppConstants.onSurface)),
                ),
                const SizedBox(height: 6),
                Text(
                  body ?? '',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _applyStatsData(dynamic data) {
    if (data is! Map) return;
    _attendancePct = ((data['attendance_percentage'] ?? 0) as num).toDouble();
    _avgScore = ((data['average_score'] ?? 0) as num).toDouble();
    _totalTests = data['total_tests'] is int ? data['total_tests'] : (data['total_tests'] as num?)?.toInt() ?? 0;
    final rawAbsentDays = data['absent_distinct_days'] ?? data['absent_days'] ?? 0;
    _absentDistinctDays = rawAbsentDays is int ? rawAbsentDays : (rawAbsentDays as num?)?.toInt() ?? 0;
    _attendancePoints = data['attendance_points'] != null ? Map<String, dynamic>.from(data['attendance_points']) : _attendancePoints;
    _testPoints = data['test_points'] != null ? Map<String, dynamic>.from(data['test_points']) : _testPoints;
    _totalPoints = data['total_points'] is int ? data['total_points'] : (data['total_points'] as num?)?.round() ?? 0;

    final List? trend = data['performance_trend'];
    _performanceTrend = (trend ?? [])
        .map<Map<String, dynamic>>((t) => {
              'test_title': t['test_title'] ?? '',
              'personal': ((t['personal'] ?? 0) as num).toDouble(),
              'class_average': ((t['class_average'] ?? 0) as num).toDouble(),
              'topper': ((t['topper'] ?? 0) as num).toDouble(),
            })
        .toList();

    final List? weekly = data['weekly_attendance'];
    _weeklyAttendance = (weekly ?? [])
        .map<BarChartPoint>((d) => BarChartPoint(d['day'] ?? '', ((d['rate'] ?? 0) as num).toDouble()))
        .toList();

    _classRank = data['class_rank'] is int ? data['class_rank'] : (data['class_rank'] as num?)?.toInt();
    _classSize = data['class_size'] is int ? data['class_size'] : (data['class_size'] as num?)?.toInt();
  }

  void _applyLeaderboard(dynamic data) {
    if (data is! List) return;
    _leaderboard = data.map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _fetchDashboardData({bool forceRefresh = false}) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    final hasCache = user?.studentId != null &&
        CacheService.getJson('/students/${user!.studentId}/stats') != null;

    if (!hasCache) {
      setState(() => _isLoading = true);
    }

    final apiService = Provider.of<ApiService>(context, listen: false);

    try {
      if (user?.studentId != null) {
        final statsRes = await apiService.getCached(
          '/students/${user!.studentId}/stats',
          freshFor: const Duration(seconds: 60),
          forceRefresh: forceRefresh,
          onCacheHit: (cached) {
            if (mounted) setState(() => _applyStatsData(cached));
          },
        );
        if (statsRes.statusCode == 200 && mounted) {
          final data = jsonDecode(statsRes.body);
          setState(() => _applyStatsData(data));
        }

        final lbRes = await apiService.getCached(
          '/students/leaderboard',
          freshFor: const Duration(seconds: 60),
          forceRefresh: forceRefresh,
          onCacheHit: (cached) {
            if (mounted) setState(() => _applyLeaderboard(cached));
          },
        );
        if (lbRes.statusCode == 200 && mounted) {
          final List data = jsonDecode(lbRes.body);
          setState(() => _applyLeaderboard(data));
        }
      }

      final unreadRes = await apiService.getCached(
        '/notifications/unread-count',
        freshFor: Duration.zero,
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) {
            setState(() => _unreadCount = cached['count'] ?? 0);
          }
        },
      );
      if (unreadRes.statusCode == 200 && mounted) {
        final data = jsonDecode(unreadRes.body);
        setState(() => _unreadCount = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to load student dashboard data: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // Called after returning from NotificationsScreen so the bell's dot
  // reflects any reads made there, instead of staying stuck until the whole
  // dashboard is recreated.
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

  int get _streakDays => (_attendancePoints['current_streak'] as num?)?.toInt() ?? 0;
  String get _rank => _classRank != null ? '#$_classRank' : '—';
  String _rankPercentile(AppLocalizations l10n) {
    if (_classRank == null || _classSize == null || _classSize == 0) return l10n.studentDashNotRankedYet;
    final pct = ((_classRank! / _classSize!) * 100).round().clamp(1, 100);
    return l10n.studentDashTopPercent(pct);
  }
  String _tier(AppLocalizations l10n) => _avgScore >= 90 ? l10n.studentDashLegendTier : (_avgScore >= 80 ? l10n.studentDashEliteTier : l10n.studentDashAspirantTier);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final l10n = AppLocalizations.of(context);
    final langCode = authProvider.currentLanguage;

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
              _fetchDashboardData(forceRefresh: true),
              _fetchTodayAbsences(forceRefresh: true),
              _fetchTeacherRemarks(forceRefresh: true),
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
                  name: user?.fullName ?? l10n.studentDashStudentFallback,
                  roleLabel: user?.grade != null ? l10n.studentDashGradeLabel(user!.grade.toString(), user.section.toString()) : l10n.studentDashStudentFallback,
                  avatarUrl: user?.avatar,
                  orgName: user?.orgName,
                  orgLogoUrl: user?.orgLogoUrl,
                  unreadCount: _unreadCount,
                  onBellTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                    if (mounted) _refreshUnreadCount();
                  },
                  onAvatarTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
                if (_isLoading) ...[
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
                if (_todayAbsences.isNotEmpty) ...[
                  const SizedBox(height: AppConstants.spaceMd),
                  _buildAbsentTodayAlert(l10n, user, langCode),
                ],
                const SizedBox(height: AppConstants.spaceLg),

                HeroBanner(
                  eyebrow: _tier(l10n).toUpperCase(),
                  title: l10n.studentDashPointsEarned(_totalPoints, _streakDays),
                  icon: Icons.emoji_events_rounded,
                ),
                const SizedBox(height: AppConstants.spaceLg),

                // 3 KPI cards matching the web dashboard (attendance / score+streak / rank)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppConstants.spaceMd,
                  crossAxisSpacing: AppConstants.spaceMd,
                  childAspectRatio: 1.35,
                  children: [
                    StatCard(icon: Icons.calendar_today, color: AppConstants.primary, value: '$_attendancePct%', label: l10n.studentDashAttendanceLabel, onTap: () => _openScreen(const StudentAttendanceScreen())),
                    PointsCard(attendancePoints: _attendancePoints, testPoints: _testPoints, totalPoints: _totalPoints),
                    StatCard(icon: Icons.emoji_events, color: Colors.blueAccent, value: _rank, label: l10n.studentDashRankLabel(_rankPercentile(l10n)), onTap: () => _openScreen(const StudentResultsScreen())),
                    StatCard(icon: Icons.local_fire_department, color: AppConstants.amber, value: '$_streakDays', label: l10n.studentDashDayStreak, onTap: () => _openScreen(const StudentAchievementsScreen())),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceMd),
                StatCard(
                  icon: Icons.event_busy_rounded,
                  color: AppConstants.error,
                  value: '$_absentDistinctDays',
                  label: '${l10n.attendanceDaysAbsent} • ${l10n.studentDashTapForDetails}',
                  onTap: user != null ? () => showAbsenceDetailsSheet(context, studentId: user.id) : null,
                ),
                const SizedBox(height: AppConstants.spaceLg),

                // Chart carousel — cycles attendance → performance → subject mastery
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
                      Text(
                        _activeChart == 'attendance'
                            ? l10n.studentDashWeeklyConsistency
                            : _activeChart == 'performance'
                                ? l10n.studentDashPerformanceTrend
                                : l10n.studentDashSubjectMastery,
                        style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      if (_activeChart == 'attendance')
                        _weeklyAttendance.isEmpty
                            ? _emptyChartState(l10n.studentDashNoAttendanceYet)
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  DonutChart(
                                    percentage: _attendancePct,
                                    size: 110,
                                    label: l10n.studentDashAttendanceShort,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: SimpleBarChart(
                                      points: _weeklyAttendance,
                                      barColor: AppConstants.primary,
                                      height: 110,
                                    ),
                                  ),
                                ],
                              )
                      else if (_activeChart == 'performance')
                        _performanceTrend.isEmpty
                            ? _emptyChartState(l10n.studentDashNoTestResultsYet)
                            : AreaLineChart(
                                height: 150,
                                xLabels: _performanceTrend.length >= 2
                                    ? [_performanceTrend.first['test_title'].toString(), _performanceTrend.last['test_title'].toString()]
                                    : _performanceTrend.map((e) => e['test_title'].toString()).toList(),
                                series: [
                                  AreaSeries(label: l10n.studentDashTrendTopper, color: AppConstants.amber, dashed: true, values: _performanceTrend.map((e) => (e['topper'] as num).toDouble()).toList()),
                                  AreaSeries(label: l10n.studentDashTrendClassAvg, color: AppConstants.outline, dashed: true, values: _performanceTrend.map((e) => (e['class_average'] as num).toDouble()).toList()),
                                  AreaSeries(label: l10n.studentDashTrendPersonal, color: AppConstants.primary, filled: true, values: _performanceTrend.map((e) => (e['personal'] as num).toDouble()).toList()),
                                ],
                                targetLine: 75,
                              )
                      else
                        _subjectRadarPoints.length < 3
                            ? _emptyChartState(l10n.studentDashNoTestResultsYet)
                            : RadarChart(
                                points: _subjectRadarPoints,
                                size: 200,
                                showLegend: true,
                              ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceMd),

                // Test Distribution Pie Chart
                if (_testPieSlices.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    decoration: BoxDecoration(
                      color: AppConstants.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                    ),
                    child: PieChartWidget(
                      slices: _testPieSlices,
                      size: 160,
                      title: l10n.studentDashTestDistribution,
                    ),
                  ),
                const SizedBox(height: AppConstants.spaceLg),

                // Teacher Remarks section directly on student homepage (R5)
                SectionHeader(
                  title: l10n.studentDashTeacherRemarksTitle,
                  actionLabel: l10n.studentDashViewAll,
                  onAction: () => _openScreen(const SettingsScreen(initialComplaintsView: true)),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                _buildTeacherRemarksSection(l10n, langCode),
                const SizedBox(height: AppConstants.spaceLg),

                // Quick Actions grid (matches web: Class Tests / Achievements / Report / Schedule)
                SectionHeader(title: l10n.studentDashActionItems),
                const SizedBox(height: AppConstants.spaceSm),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppConstants.spaceSm,
                  crossAxisSpacing: AppConstants.spaceSm,
                  childAspectRatio: 1.7,
                  children: [
                    _quickAction(Icons.event_note_rounded, AppConstants.error, '$_totalTests', l10n.studentDashClassTests, () => _openScreen(const StudentResultsScreen())),
                    _quickAction(Icons.workspace_premium_rounded, AppConstants.secondary, l10n.studentDashCabinet, l10n.studentDashAchievements, () => _openScreen(const StudentAchievementsScreen())),
                    _quickAction(Icons.event_busy_rounded, AppConstants.primary, l10n.studentDashApply, l10n.studentDashLeaveRequest, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentLeaveRequestScreen()))),
                    _quickAction(Icons.calendar_today_rounded, AppConstants.secondary, l10n.studentDashScheduleValue, l10n.studentDashLectures, () => _openScreen(const StudentScheduleScreen())),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceLg),

                // Attendance Rankers leaderboard
                SectionHeader(title: l10n.studentDashAttendanceRankers, actionLabel: l10n.studentDashViewAll, onAction: () => _openScreen(const StudentAchievementsScreen())),
                const SizedBox(height: AppConstants.spaceSm),
                if (_leaderboard.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    alignment: Alignment.center,
                    child: Text(
                      l10n.studentDashNoClassmatesYet,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                    ),
                  )
                else
                  ..._leaderboard.asMap().entries.expand((entry) {
                    final idx = entry.key;
                    final e = entry.value;
                    final rank = idx + 1;
                    final badgeColor = rank == 1
                        ? const Color(0xFFFACC15)
                        : rank == 3
                            ? const Color(0xFFFB923C)
                            : AppConstants.outline;
                    final isMe = e['is_me'] == true;
                    final name = isMe ? (user?.fullName.split(' ').first ?? l10n.studentDashYou) : (e['name'] ?? '');
                    return [
                      _leaderboardRow(
                        rank,
                        name,
                        '${e['streak_days'] ?? 0} ${l10n.studentDashDayStreak}',
                        '${e['attendance_pct'] ?? 0}%',
                        l10n.studentDashPointsSuffix((e['total_points'] as num?)?.toInt() ?? 0),
                        badgeColor,
                        isMe: isMe,
                        youBadge: l10n.studentDashYouBadge,
                      ),
                      const SizedBox(height: 8),
                    ];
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

  Widget _buildAbsentTodayAlert(AppLocalizations l10n, dynamic user, String langCode) {
    return GestureDetector(
      key: const Key('absent_today_alert_card'),
      onTap: user != null ? () => showAbsenceDetailsSheet(context, studentId: user.id) : null,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.error, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppConstants.error.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppConstants.error,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.studentDashAbsentTodayTitle,
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF991B1B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.studentDashAbsentTodaySubtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFB91C1C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._todayAbsences.take(3).map((abs) {
                    final subject = (abs['subject']?.toString().trim().isNotEmpty ?? false)
                        ? abs['subject'].toString().trim()
                        : l10n.commonGeneralSubject;
                    final grade = abs['grade']?.toString() ?? '';
                    final section = abs['section']?.toString() ?? '';
                    final cls = (abs['class_label']?.toString().trim().isNotEmpty ?? false)
                        ? abs['class_label'].toString().trim()
                        : '$grade${section.isNotEmpty ? '-$section' : ''}';
                    final teacher = (abs['assigned_teacher_name']?.toString().trim().isNotEmpty ?? false)
                        ? abs['assigned_teacher_name'].toString().trim()
                        : (abs['teacher_name']?.toString().trim() ?? '');
                    final parts = <String>[
                      subject,
                      if (cls.isNotEmpty) l10n.settingsClassLabel(cls),
                      if (teacher.isNotEmpty) teacher,
                    ];
                    return Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• ${parts.join(' · ')}',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7F1D1D),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF991B1B)),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherRemarksSection(AppLocalizations l10n, String langCode) {
    if (_teacherRemarks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_outlined, color: AppConstants.emerald, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.studentComplaintsEmptyTitle,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _teacherRemarks.take(4).map((item) {
        final subject = (item['subject']?.toString().trim().isNotEmpty ?? false)
            ? item['subject'].toString().trim()
            : l10n.commonGeneralSubject;
        final date = item['date']?.toString() ?? '';
        final teacher = (item['teacher_name']?.toString().trim().isNotEmpty ?? false)
            ? item['teacher_name'].toString().trim()
            : l10n.commonTeacherFallback;
        final rawText = item['complaint_text']?.toString() ?? '';
        final formattedText = NotificationL10n.formatComplaintLines(rawText, langCode);
        final displayBody = formattedText.isNotEmpty
            ? formattedText
            : (item['complaint_type']?.toString().isNotEmpty == true
                ? item['complaint_type'].toString()
                : l10n.settingsComplaintsDefaultLine);

        return Container(
          margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          decoration: BoxDecoration(
            color: AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      subject,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ),
                  if (date.isNotEmpty)
                    Text(
                      date,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                displayBody,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.onSurface,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded, size: 14, color: AppConstants.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    '${l10n.studentComplaintsTeacherLabel}: $teacher',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _emptyChartState(String message) {
    return SizedBox(
      height: 130,
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
        ),
      ),
    );
  }

  Widget _quickAction(IconData icon, Color color, String value, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceSm),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leaderboardRow(int rank, String name, String streak, String pct, String pts, Color badgeColor, {required bool isMe, required String youBadge}) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceSm),
      decoration: BoxDecoration(
        color: isMe ? AppConstants.primary.withOpacity(0.06) : AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: isMe ? AppConstants.primary.withOpacity(0.2) : AppConstants.outlineVariant.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppConstants.primary.withOpacity(0.1),
                child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold)),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                  child: Center(child: Text('$rank', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold))),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppConstants.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface)))),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: AppConstants.primary, borderRadius: BorderRadius.circular(20)),
                        child: Text(youBadge, style: const TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ],
                ),
                Text(streak, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(pct, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              Text(pts, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
            ],
          ),
        ],
      ),
    );
  }
}
