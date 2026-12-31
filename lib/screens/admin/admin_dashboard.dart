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
import '../../widgets/simple_bar_chart.dart';
import '../../widgets/trend_line_chart.dart';
import '../../widgets/role_bottom_nav.dart';
import '../shared/notifications_screen.dart';
import '../shared/settings_screen.dart';
import 'user_management_screen.dart';
import 'reports_screen.dart';
import 'statistics_screen.dart';
import 'chat_logs_screen.dart';
import 'sms_logs_screen.dart';
import '../../widgets/dashboard_drawer.dart';
import '../../widgets/account_switch_sheet.dart';
import '../../l10n/generated/app_localizations.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isLoading = true;
  int _unreadNotifs = 0;

  String _scope = 'overall'; // overall | class | teacher
  String? _classId;
  String? _teacherId;
  List<dynamic> _teacherOptions = [];
  List<dynamic> _classListData = [];

  Map<String, dynamic>? _analytics;

  List<String> get _classOptions => _classListData.map((c) => '${c['grade']}-${c['section']}').toList();

  @override
  void initState() {
    super.initState();
    final cached = CacheService.getJson('/admin/analytics?type=overall');
    if (cached is Map) {
      _analytics = Map<String, dynamic>.from(cached);
    }
    _loadTeacherOptions();
    _loadClassOptions();
    _fetchAnalytics();
    _fetchUnread();
  }

  Future<void> _loadClassOptions({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/classes',
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
      );
      if (res.statusCode == 200 && mounted) {
        final List data = jsonDecode(res.body);
        setState(() {
          _classListData = data;
          if (data.isNotEmpty) _classId = '${data.first['grade']}-${data.first['section']}';
        });
      }
    } catch (e) {
      print('Failed to load classes for scope filter: $e');
    }
  }

  void _openUserManagement(String tab) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => UserManagementScreen(initialTab: tab)));
  }

  void _openReports() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).adminDashComingSoon(feature))));
  }

  Future<void> _loadTeacherOptions({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/teachers',
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
      );
      if (res.statusCode == 200 && mounted) {
        final List data = jsonDecode(res.body);
        setState(() {
          _teacherOptions = data;
          if (data.isNotEmpty) _teacherId = data.first['id']?.toString();
        });
      }
    } catch (e) {
      print('Failed to load teachers for scope filter: $e');
    }
  }

  Future<void> _fetchUnread({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/notifications/unread-count',
        freshFor: const Duration(seconds: 30),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) setState(() => _unreadNotifs = cached['count'] ?? 0);
        },
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        setState(() => _unreadNotifs = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to load unread count: $e');
    }
  }

  Future<void> _fetchAnalytics({bool forceRefresh = false}) async {
    final params = <String, String>{'type': _scope};
    if (_scope == 'class' && _classId != null) params['class_id'] = _classId!;
    if (_scope == 'teacher' && _teacherId != null) params['teacher_id'] = _teacherId!;
    final cacheKey = '/admin/analytics?type=$_scope${_scope == "class" && _classId != null ? "&class_id=$_classId" : ""}${_scope == "teacher" && _teacherId != null ? "&teacher_id=$_teacherId" : ""}';

    if (_analytics == null) {
      setState(() => _isLoading = true);
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.getCached(
        '/admin/analytics',
        params: params,
        customCacheKey: cacheKey,
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) {
            setState(() {
              _analytics = Map<String, dynamic>.from(cached);
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _analytics = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load admin analytics: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final a = _analytics;

    final totalStudents = a?['total_students'] ?? 0;
    final totalTeachers = a?['total_teachers'] ?? 0;
    final attendanceRate = (a?['attendance_rate'] ?? 0.0).toString();
    final avgResults = (a?['avg_results'] ?? 0.0).toString();
    final List subjectPerformance = a?['subject_performance'] ?? const [];
    final List attendanceTrend = a?['attendance_trend'] ?? const [];
    final List gradeTrend = a?['grade_trend'] ?? const [];
    final List sectionComparison = a?['section_comparison'] ?? const [];
    final List facultySpotlight = a?['faculty_spotlight'] ?? [];
    final List highPerformers = a?['high_performers'] ?? [];
    final List attendanceWarnings = a?['attendance_warnings'] ?? [];

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: DashboardDrawer(
        unreadNotificationsCount: _unreadNotifs,
        onNotificationsClosed: _fetchUnread,
      ),
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final authProvider = Provider.of<AuthProvider>(context, listen: false);
            await Future.wait([
              authProvider.refreshProfile(),
              _fetchAnalytics(forceRefresh: true),
              _fetchUnread(forceRefresh: true),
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
                  name: user?.fullName ?? l10n.adminDashAdminFallback,
                  roleLabel: l10n.settingsRoleAdmin,
                  avatarUrl: user?.avatar,
                  orgName: user?.orgName,
                  orgLogoUrl: user?.orgLogoUrl,
                  unreadCount: _unreadNotifs,
                  onBellTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                    if (mounted) _fetchUnread();
                  },
                  onAvatarTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  onSwitchProfile: authProvider.linkedProfiles.isNotEmpty ? () => showAccountSwitchSheet(context) : null,
                  onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                // Scope filter (Overall / Class Wise / Teacher Wise)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                  child: Row(
                    children: [
                      _scopeTab('overall', l10n.adminDashScopeOverall),
                      _scopeTab('class', l10n.adminDashScopeClass),
                      _scopeTab('teacher', l10n.adminDashScopeTeacher),
                    ],
                  ),
                ),
                if (_scope == 'class' && _classOptions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _dropdownField(_classId, _classOptions, (v) {
                    setState(() => _classId = v!);
                    _fetchAnalytics();
                  }),
                ],
                if (_scope == 'teacher' && _teacherOptions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _dropdownField(
                    _teacherId,
                    _teacherOptions.map((t) => t['id'].toString()).toList(),
                    (v) {
                      setState(() => _teacherId = v);
                      _fetchAnalytics();
                    },
                    labels: {for (var t in _teacherOptions) t['id'].toString(): t['full_name']?.toString() ?? ''},
                  ),
                ],
                const SizedBox(height: AppConstants.spaceLg),

                if (_isLoading)
                  const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
                else ...[
                  // KPI Bento Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppConstants.spaceMd,
                    crossAxisSpacing: AppConstants.spaceMd,
                    childAspectRatio: 1.35,
                    children: [
                      StatCard(icon: Icons.groups, color: AppConstants.primary, value: '$totalStudents', label: l10n.teacherDashTotalStudents, onTap: () => _openUserManagement('students')),
                      StatCard(icon: Icons.badge, color: AppConstants.secondary, value: '$totalTeachers', label: l10n.adminDashTotalTeachers, onTap: () => _openUserManagement('teachers')),
                      StatCard(icon: Icons.how_to_reg, color: AppConstants.error, value: '$attendanceRate%', label: l10n.reportsAttendanceRate, onTap: _openReports),
                      StatCard(icon: Icons.insights, color: AppConstants.amber, value: '$avgResults%', label: l10n.adminDashAvgResults, onTap: _openReports),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Quick Audit Action Panel
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _quickActionChip(Icons.query_stats_rounded, l10n.statsTitle, filled: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatisticsScreen()))),
                        const SizedBox(width: 8),
                        _quickActionChip(Icons.visibility_outlined, l10n.adminDashAuditChatLogs, filled: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatLogsScreen()))),
                        const SizedBox(width: 8),
                        _quickActionChip(Icons.sms_outlined, l10n.adminDashAuditSmsLogs, filled: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmsLogsScreen()))),
                        const SizedBox(width: 8),
                        _quickActionChip(Icons.calendar_today_outlined, l10n.adminDashClassSchedules, onTap: () => _comingSoon(l10n.adminDashScheduleManagement)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Attendance Trend
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.adminDashAttendanceTrend, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: AppConstants.spaceMd),
                        SimpleBarChart(
                          height: 130,
                          barColor: AppConstants.primary,
                          highlightIndex: attendanceTrend.length - 1,
                          points: attendanceTrend.map((e) => BarChartPoint(e['month'].toString(), (e['rate'] as num).toDouble())).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceMd),

                  // Academic Grade Trend
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.adminDashAcademicGradeTrend, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: AppConstants.spaceMd),
                        TrendLineChart(
                          height: 110,
                          xLabels: gradeTrend.map((e) => e['label'].toString()).toList().cast<String>(),
                          series: [
                            TrendSeries(label: l10n.adminDashScoreLabel, color: AppConstants.secondary, values: gradeTrend.map((e) => (e['score'] as num).toDouble()).toList()),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceMd),

                  // Subject Performance
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.adminDashSubjectPerformance, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: AppConstants.spaceMd),
                        ...subjectPerformance.map((subj) {
                          final score = (subj['score'] as num).toDouble();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(subj['name'].toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                    Text('${score.toStringAsFixed(0)}%', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: LinearProgressIndicator(
                                    value: (score / 100).clamp(0.0, 1.0),
                                    minHeight: 7,
                                    backgroundColor: AppConstants.outlineVariant.withOpacity(0.3),
                                    valueColor: const AlwaysStoppedAnimation<Color>(AppConstants.primary),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceMd),

                  // Section Comparison
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.adminDashSectionComparison, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: AppConstants.spaceMd),
                        SizedBox(
                          height: 110,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: sectionComparison.map<Widget>((s) {
                              final attendance = ((s['attendance'] as num?) ?? 0).toDouble();
                              final avgResult = ((s['avg_result'] as num?) ?? 0).toDouble();
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(width: 14, height: (attendance * 0.7).clamp(4.0, 70.0), decoration: BoxDecoration(color: AppConstants.primary, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                                      const SizedBox(width: 4),
                                      Container(width: 14, height: (avgResult * 0.7).clamp(4.0, 70.0), decoration: BoxDecoration(color: AppConstants.secondary, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(s['section'].toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _legendDot(AppConstants.primary, l10n.adminDashAttendancePercentLegend),
                            const SizedBox(width: 12),
                            _legendDot(AppConstants.secondary, l10n.adminDashAvgResultPercentLegend),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  if (facultySpotlight.isNotEmpty) ...[
                    SectionHeader(title: l10n.adminDashFacultySpotlight),
                    const SizedBox(height: AppConstants.spaceSm),
                    Container(
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                      child: Column(
                        children: facultySpotlight.map<Widget>((fac) {
                          return Padding(
                            padding: const EdgeInsets.all(AppConstants.spaceMd),
                            child: Row(
                              children: [
                                CircleAvatar(radius: 20, backgroundColor: AppConstants.primary.withOpacity(0.1), backgroundImage: fac['avatar'] != null ? NetworkImage(fac['avatar']) : null),
                                const SizedBox(width: AppConstants.spaceMd),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(fac['name']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                      Text('${fac['subjects'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                    ],
                                  ),
                                ),
                                Text(fac['success']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                  ],

                  if (highPerformers.isNotEmpty) ...[
                    SectionHeader(title: l10n.adminDashHighPerformers),
                    const SizedBox(height: AppConstants.spaceSm),
                    ...highPerformers.map<Widget>((p) => _spotlightRow(p['initials']?.toString() ?? '?', p['name']?.toString() ?? '', '${p['grade'] ?? ''} • ${p['section'] ?? ''}', p['gpa']?.toString() ?? '', AppConstants.emerald)),
                    const SizedBox(height: AppConstants.spaceLg),
                  ],

                  if (attendanceWarnings.isNotEmpty) ...[
                    SectionHeader(title: l10n.adminDashAttendanceAlerts, actionLabel: l10n.studentDashViewAll, onAction: () => _openUserManagement('students')),
                    const SizedBox(height: AppConstants.spaceSm),
                    ...attendanceWarnings.map<Widget>((w) => _spotlightRow(w['initials']?.toString() ?? '?', w['name']?.toString() ?? '', '${w['grade'] ?? ''} • ${w['section'] ?? ''}', w['rate']?.toString() ?? '', AppConstants.error, onTap: () => _openUserManagement('students'))),
                  ],
                ],
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const RoleBottomNav(active: NavTab.home),
    );
  }

  Widget _scopeTab(String value, String label) {
    final isActive = _scope == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _scope = value);
          _fetchAnalytics();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(color: isActive ? AppConstants.primary : Colors.transparent, borderRadius: BorderRadius.circular(11)),
          alignment: Alignment.center,
          child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant))),
        ),
      ),
    );
  }

  Widget _dropdownField(String? value, List<String> options, ValueChanged<String?> onChanged, {Map<String, String>? labels}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
          items: options.map((o) => DropdownMenuItem(value: o, child: Text(labels?[o] ?? o, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _quickActionChip(IconData icon, String label, {bool filled = false, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? AppConstants.primary : AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: filled ? null : Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: filled ? Colors.white : AppConstants.primary),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: filled ? Colors.white : AppConstants.primary))),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 5),
        Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
      ],
    );
  }

  Widget _spotlightRow(String initials, String name, String subtitle, String value, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
        child: Row(
          children: [
            CircleAvatar(radius: 16, backgroundColor: color.withOpacity(0.12), child: Text(initials, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color))),
            const SizedBox(width: AppConstants.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  Text(subtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                ],
              ),
            ),
            Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))),
          ],
        ),
      ),
    );
  }
}
