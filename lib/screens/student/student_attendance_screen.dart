import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/absence_details_sheet.dart';
import '../../widgets/simple_bar_chart.dart';
import '../../widgets/donut_chart.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/report_widgets.dart';
import '../../widgets/language_toggle.dart';
import '../../utils/report_utils.dart';
import '../../l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

class StudentAttendanceScreen extends StatefulWidget {
  const StudentAttendanceScreen({Key? key}) : super(key: key);

  @override
  State<StudentAttendanceScreen> createState() => _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen> {
  bool _isLoading = true;
  double _percentage = 0;
  int _total = 0;
  int _present = 0;
  int _absent = 0;
  int _absentDistinctDays = 0;
  int _late = 0;
  List<dynamic> _records = [];
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  DateTime get _monthStart => DateTime(_calendarMonth.year, _calendarMonth.month, 1);
  DateTime get _monthEnd => DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0);
  Map<String, String> get _dateStatusMap => buildDayStatusMap(_records);

  void _shiftMonth(int delta) {
    setState(() => _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + delta, 1));
  }

  // Derived client-side from _records — no separate API round-trip needed
  // since each record already carries subject/date/status.
  List<Map<String, dynamic>> get _subjectAttendance {
    final Map<String, List<dynamic>> bySubject = {};
    for (final r in _records) {
      final subject = (r['subject']?.toString().isNotEmpty ?? false) ? r['subject'].toString() : AppLocalizations.of(context).attendanceGeneralSubject;
      bySubject.putIfAbsent(subject, () => []).add(r);
    }
    return bySubject.entries.map((e) {
      final total = e.value.length;
      final present = e.value.where((r) => r['status'] == 'present' || r['status'] == 'late').length;
      final pct = total > 0 ? (present / total) * 100 : 0.0;
      return {'subject': e.key, 'pct': double.parse(pct.toStringAsFixed(1))};
    }).toList();
  }

  List<BarChartPoint> get _monthlyTrend {
    final Map<String, List<dynamic>> byMonth = {};
    for (final r in _records) {
      final dateStr = r['date']?.toString();
      if (dateStr == null || dateStr.length < 7) continue;
      final key = dateStr.substring(0, 7); // YYYY-MM
      byMonth.putIfAbsent(key, () => []).add(r);
    }
    final sortedKeys = byMonth.keys.toList()..sort();
    final locale = Localizations.localeOf(context).languageCode;
    return sortedKeys.take(6).map((key) {
      final recs = byMonth[key]!;
      final total = recs.length;
      final present = recs.where((r) => r['status'] == 'present' || r['status'] == 'late').length;
      final pct = total > 0 ? (present / total) * 100 : 0.0;
      final monthNum = int.tryParse(key.substring(5, 7)) ?? 1;
      final label = monthNum >= 1 && monthNum <= 12 ? DateFormat.MMM(locale).format(DateTime(2000, monthNum)) : '';
      return BarChartPoint(label, double.parse(pct.toStringAsFixed(1)));
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _applyStats(dynamic data) {
    if (data is! Map) return;
    _percentage = (data['percentage'] ?? 0).toDouble();
    _total = data['total'] ?? 0;
    _present = data['present'] ?? 0;
    _absent = data['absent'] ?? 0;
    _absentDistinctDays = (data['absent_distinct_days'] ?? data['absent_days'] ?? _absent) is int
        ? (data['absent_distinct_days'] ?? data['absent_days'] ?? _absent)
        : ((data['absent_distinct_days'] ?? data['absent_days'] ?? _absent) as num).toInt();
    _late = data['late'] ?? 0;
  }

  Future<void> _fetchData({bool forceRefresh = false}) async {
    if (forceRefresh || _records.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final statsRes = await apiService.getCached(
        '/attendance/stats/${user.id}',
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted) {
            setState(() {
              _applyStats(cached);
              _isLoading = false;
            });
          }
        },
      );
      if (statsRes.statusCode == 200) {
        _applyStats(jsonDecode(statsRes.body));
      }

      final recordsRes = await apiService.getCached(
        '/attendance',
        params: {'student_id': user.id},
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() => _records = cached);
          }
        },
      );
      if (recordsRes.statusCode == 200) {
        _records = jsonDecode(recordsRes.body);
      }
    } catch (e) {
      print('Failed to load attendance tracker data: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.attendanceTrackerTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : RefreshIndicator(
              onRefresh: () => _fetchData(forceRefresh: true),
              color: AppConstants.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Donut gauge + KPI cards
                    Row(
                      children: [
                        DonutChart(percentage: _percentage, size: 130, label: l10n.attendancePercentageLabel),
                        const SizedBox(width: AppConstants.spaceMd),
                        Expanded(
                          child: Column(
                            children: [
                              StatCard(icon: Icons.event_available, color: AppConstants.emerald, value: '$_present/$_total', label: l10n.attendanceDaysPresent),
                              const SizedBox(height: AppConstants.spaceSm),
                              StatCard(
                                icon: Icons.event_busy,
                                color: AppConstants.error,
                                value: '$_absentDistinctDays',
                                label: '${l10n.attendanceDaysAbsent} • ${l10n.studentDashTapForDetails}',
                                onTap: () {
                                  final user = Provider.of<AuthProvider>(context, listen: false).user;
                                  if (user != null) {
                                    showAbsenceDetailsSheet(context, studentId: user.id);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceLg),

                    // Badges
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _badge(Icons.workspace_premium, l10n.attendanceBadgeExcellent, AppConstants.amber, active: _percentage >= 90),
                        _badge(Icons.military_tech, l10n.attendanceBadgePunctuality, AppConstants.secondary, active: _late == 0 && _total > 0),
                        _badge(Icons.calendar_month_rounded, l10n.attendanceBadgePerfectMonth, AppConstants.outline, active: _percentage >= 99),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceLg),

                    Container(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.attendanceMonthlyTrend, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          const SizedBox(height: AppConstants.spaceMd),
                          _monthlyTrend.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 24),
                                  child: Center(
                                    child: Text(l10n.attendanceNoHistoryYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                  ),
                                )
                              : SimpleBarChart(
                                  height: 120,
                                  highlightIndex: _monthlyTrend.length - 1,
                                  points: _monthlyTrend,
                                ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    Container(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.attendanceSubjectPerformance, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          const SizedBox(height: AppConstants.spaceMd),
                          if (_subjectAttendance.isEmpty)
                            Center(
                              child: Text(l10n.attendanceNoHistoryYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                            ),
                          ..._subjectAttendance.map((s) => Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(s['subject'], style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurface))),
                                        Text('${s['pct']}%', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: LinearProgressIndicator(
                                        value: (s['pct'] as double) / 100,
                                        minHeight: 7,
                                        backgroundColor: AppConstants.outlineVariant.withOpacity(0.3),
                                        valueColor: const AlwaysStoppedAnimation<Color>(AppConstants.primary),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    CalendarPatternSection(
                      dateStatusMap: _dateStatusMap,
                      start: _monthStart,
                      end: _monthEnd,
                      title: l10n.attendanceCalendarTitle,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left_rounded, color: AppConstants.onSurfaceVariant),
                            onPressed: () => _shiftMonth(-1),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          SizedBox(
                            width: 88,
                            child: Text(
                              '${DateFormat.MMMM(Localizations.localeOf(context).languageCode).format(_calendarMonth)} ${_calendarMonth.year}',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right_rounded, color: AppConstants.onSurfaceVariant),
                            onPressed: () => _shiftMonth(1),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _badge(IconData icon, String label, Color color, {required bool active}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.12) : AppConstants.outlineVariant.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: active ? color : AppConstants.outline),
          const SizedBox(width: 6),
          Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: active ? color : AppConstants.outline))),
        ],
      ),
    );
  }
}
