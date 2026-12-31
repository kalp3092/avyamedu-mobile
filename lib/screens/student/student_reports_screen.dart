import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/report_utils.dart';
import '../../widgets/report_widgets.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';

import '../../utils/export_utils.dart';
import '../../l10n/generated/app_localizations.dart';

// Mobile port of AcademicsHub.jsx's "Detailed Attendance Report" (STUDENT
// role branch of activeTab === 'reports'). Same math (computeReportStats /
// getMonthlyBreakdown / buildCalendarCells in report_utils.dart), same real
// /students + /attendance data, no backend changes.
class StudentReportsScreen extends StatefulWidget {
  const StudentReportsScreen({Key? key}) : super(key: key);

  @override
  State<StudentReportsScreen> createState() => _StudentReportsScreenState();
}

class _StudentReportsScreenState extends State<StudentReportsScreen> {
  bool _isLoading = true;
  List<dynamic> _attendance = [];
  List<dynamic> _results = [];
  DateTime? _joinDate;

  String _preset = 'joining';
  late DateTime _rangeStart;
  late DateTime _rangeEnd;
  String _subject = 'All';

  @override
  void initState() {
    super.initState();
    _rangeEnd = DateTime.now();
    _rangeStart = DateTime.now();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    if (forceRefresh || _attendance.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      if (user.studentId != null) {
        final stuRes = await apiService.getCached(
          '/students/${user.studentId}',
          freshFor: const Duration(minutes: 2),
          forceRefresh: forceRefresh,
        );
        if (stuRes.statusCode == 200) {
          final data = jsonDecode(stuRes.body);
          final memberSince = data['member_since']?.toString();
          if (memberSince != null && memberSince.isNotEmpty) {
            _joinDate = DateTime.tryParse(memberSince.split('T').first);
          }
        }
      }
    } catch (e) {
      print('Failed to load report data: $e');
    }
    _applyPreset(_preset, loadReport: false);
    await _loadReportData(forceRefresh: forceRefresh);
    if (mounted) setState(() => _isLoading = false);
  }

  // Refetches attendance + results for the current subject/period filters —
  // called on initial load and whenever the subject, preset, or custom date
  // range changes.
  Future<void> _loadReportData({bool forceRefresh = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;
    try {
      final attParams = {'student_id': user.id};
      if (_subject != 'All') attParams['subject'] = _subject;
      final attRes = await apiService.getCached(
        '/attendance',
        params: attParams,
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() => _attendance = cached);
          }
        },
      );
      if (attRes.statusCode == 200 && mounted) {
        setState(() => _attendance = jsonDecode(attRes.body));
      }

      final resultsParams = {
        'student_id': user.id,
        'start_date': isoDate(_effectiveStart),
        'end_date': isoDate(_rangeEnd),
      };
      if (_subject != 'All') resultsParams['subject'] = _subject;
      final resultsRes = await apiService.getCached(
        '/results',
        params: resultsParams,
        freshFor: const Duration(seconds: 90),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() => _results = cached);
          }
        },
      );
      if (resultsRes.statusCode == 200 && mounted) {
        setState(() => _results = jsonDecode(resultsRes.body));
      }
    } catch (e) {
      print('Failed to load attendance/results for reports: $e');
    }
  }

  void _applyPreset(String preset, {bool loadReport = true}) {
    setState(() {
      _preset = preset;
      if (preset != 'custom') {
        final r = computePresetRange(preset, joinDate: _joinDate);
        _rangeStart = r.start;
        _rangeEnd = r.end;
      }
    });
    if (loadReport && preset != 'custom') _loadReportData();
  }

  void _onSubjectChanged(String subject) {
    setState(() => _subject = subject);
    _loadReportData();
  }

  // Clamp the period to never start before the student's real join date —
  // mirrors getStudentRoleReport's start clamping on the website.
  DateTime get _effectiveStart {
    if (_joinDate != null && _rangeStart.isBefore(_joinDate!)) return _joinDate!;
    return _rangeStart;
  }

  Future<void> _exportPdf(dynamic user, ReportStats stats, List<MonthBreakdown> breakdown) async {
    final l10n = AppLocalizations.of(context);
    final name = user?.fullName ?? l10n.studentDashStudentFallback;
    await exportReportPdf(
      context: context,
      title: l10n.reportsDetailedAttendanceReportTitle,
      subtitle: '$name — ${l10n.reportsDateRange(dmyDate(_effectiveStart), dmyDate(_rangeEnd))}',
      summary: {
        l10n.reportsTotalDays: '${stats.schoolDays}',
        l10n.reportsPresentDays: '${stats.present}',
        l10n.reportsAbsentDays: '${stats.absent}',
        l10n.reportsAttendanceRate: '${stats.rate}%',
      },
      tables: [
        PdfTableSection(
          heading: l10n.reportsMonthlyBreakdownHeading,
          columns: [l10n.reportsColMonth, l10n.reportsTotalDays, l10n.reportsColPresent, l10n.reportsColAbsent, l10n.reportsColRate],
          rows: breakdown.map((m) => [m.monthName, '${m.totalDays}', '${m.present}', '${m.absent}', '${m.rate}%']).toList(),
        ),
      ],
      filename: 'attendance_report_${name.toString().replaceAll(' ', '_')}.pdf',
    );
  }

  Future<void> _exportCsv(dynamic user, ReportStats stats, List<MonthBreakdown> breakdown, List<IndividualTestRow> testRows) async {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final name = user?.fullName ?? l10n.studentDashStudentFallback;
    final content = buildIndividualReportCsv(
      name: name,
      phone: user?.phone ?? l10n.settingsNotProvided,
      stats: stats,
      start: _effectiveStart,
      end: _rangeEnd,
      breakdown: breakdown,
      testRows: testRows,
      langCode: langCode,
    );
    await exportReportCsv(context, filename: 'attendance_report_${name.toString().replaceAll(' ', '_')}.csv', csvContent: content);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = Provider.of<AuthProvider>(context).user;
    final langCode = Localizations.localeOf(context).languageCode;
    final stats = computeReportStats(_attendance, _effectiveStart, _rangeEnd);
    final breakdown = getMonthlyBreakdown(stats.dateStatusMap, _effectiveStart, _rangeEnd, langCode: langCode);
    final testRows = mapIndividualTestRows(_results);
    final subjectOptions = (user?.subjects as List?)?.map((s) => s.toString()).toList() ?? <String>[];

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.reportsPerformanceReportsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 20, color: AppConstants.primary),
            tooltip: l10n.reportsExportPdf,
            onPressed: _isLoading ? null : () => _exportPdf(user, stats, breakdown),
          ),
          const LanguageToggle(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : RefreshIndicator(
              onRefresh: () => _load(forceRefresh: true),
              color: AppConstants.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _profileCard(context, user, stats, subjectOptions),
                    const SizedBox(height: AppConstants.spaceLg),
                    ReportStatGrid(stats: stats),
                    if (stats.rate < 75) ...[
                      const SizedBox(height: AppConstants.spaceMd),
                      const AttentionBanner(),
                    ],
                    const SizedBox(height: AppConstants.spaceLg),
                    MonthlyBreakdownSection(breakdown: breakdown),
                    const SizedBox(height: AppConstants.spaceLg),
                    CalendarPatternSection(dateStatusMap: stats.dateStatusMap, start: _effectiveStart, end: _rangeEnd),
                    const SizedBox(height: AppConstants.spaceLg),
                    TestResultsSection(rows: testRows, subjectLabel: _subject == 'All' ? '' : _subject),
                    const SizedBox(height: AppConstants.spaceMd),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _exportPdf(user, stats, breakdown),
                            icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                            label: Text(l10n.reportsExportPdf, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _exportCsv(user, stats, breakdown, testRows),
                            icon: const Icon(Icons.table_view_rounded, size: 16),
                            label: Text(l10n.reportsExportCsv, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                            style: OutlinedButton.styleFrom(foregroundColor: AppConstants.primary, side: const BorderSide(color: AppConstants.primary), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _profileCard(BuildContext context, dynamic user, ReportStats stats, List<String> subjectOptions) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppConstants.primary.withOpacity(0.12),
                backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                child: user?.avatar == null ? Text(user?.fullName?.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'S', style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 17)) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.fullName ?? l10n.studentDashStudentFallback, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    Text(l10n.reportsGradeSectionRoll(user?.grade?.toString() ?? '-', user?.section?.toString() ?? '-', user?.rollNumber?.toString() ?? '-'), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                    Text(l10n.reportsPeriodLabel(dmyDate(_effectiveStart), dmyDate(_rangeEnd)), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          const Divider(height: 1),
          const SizedBox(height: AppConstants.spaceMd),
          if (subjectOptions.isNotEmpty) ...[
            SubjectFilter(subjects: subjectOptions, selected: _subject, onChanged: _onSubjectChanged),
            const SizedBox(height: AppConstants.spaceMd),
          ],
          ReportPeriodFilter(
            presets: localizedDatePresets(l10n),
            selectedPreset: _preset,
            onPresetChanged: _applyPreset,
            startDate: _rangeStart,
            endDate: _rangeEnd,
            minDate: _joinDate,
            onStartChanged: (d) {
              setState(() => _rangeStart = d);
              _loadReportData();
            },
            onEndChanged: (d) {
              setState(() => _rangeEnd = d);
              _loadReportData();
            },
          ),
        ],
      ),
    );
  }
}
