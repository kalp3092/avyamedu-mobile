import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../utils/report_utils.dart';
import '../l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

// Shared building blocks for the Performance Reports screens (student and
// teacher/admin) — keeps the two screens visually consistent and avoids
// duplicating the stat-card / monthly-breakdown / calendar-pattern layouts.

class ReportStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const ReportStatCard({Key? key, required this.label, required this.value, required this.icon, required this.color}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      height: 92,
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label.toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.4))),
          Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)))),
            ],
          ),
        ],
      ),
    );
  }
}

// The 4-tile grid used for both the student's own report and the
// teacher/admin's individual-student report (Total / Present / Absent / Rate).
class ReportStatGrid extends StatelessWidget {
  final ReportStats stats;
  const ReportStatGrid({Key? key, required this.stats}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rateColor = stats.rate < 75 ? AppConstants.error : AppConstants.primary;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.6,
      children: [
        ReportStatCard(label: l10n.reportsTotalDays, value: '${stats.schoolDays}', icon: Icons.calendar_today_rounded, color: AppConstants.primary),
        ReportStatCard(label: l10n.reportsPresentDays, value: '${stats.present}', icon: Icons.check_circle_rounded, color: AppConstants.emerald),
        ReportStatCard(label: l10n.reportsAbsentDays, value: '${stats.absent}', icon: Icons.cancel_rounded, color: AppConstants.error),
        ReportStatCard(label: l10n.reportsAttendanceRate, value: '${stats.rate}%', icon: Icons.trending_up_rounded, color: rateColor),
      ],
    );
  }
}

class AttentionBanner extends StatelessWidget {
  final String? message;
  const AttentionBanner({Key? key, this.message}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppConstants.errorContainer.withOpacity(0.5), borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.error.withOpacity(0.3))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppConstants.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.reportWidgetsAttentionRequired, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppConstants.error))),
                const SizedBox(height: 2),
                Text(message ?? l10n.reportWidgetsDefaultAttentionMessage, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.error))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MonthlyBreakdownSection extends StatelessWidget {
  final List<MonthBreakdown> breakdown;
  const MonthlyBreakdownSection({Key? key, required this.breakdown}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reportsMonthlyBreakdownHeading, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        const SizedBox(height: 10),
        ...breakdown.map((m) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(m.monthName, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                      Text('${m.rate}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: m.rate < 75 ? AppConstants.error : AppConstants.primary))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _kv(l10n.reportWidgetsTotalLabel, '${m.totalDays}', AppConstants.onSurface),
                      const SizedBox(width: 16),
                      _kv(l10n.teacherReportsPresentWord, '${m.present}', AppConstants.emerald),
                      const SizedBox(width: 16),
                      _kv(l10n.teacherReportsAbsentWord, '${m.absent}', AppConstants.error),
                    ],
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _kv(String label, String value, Color color) {
    return Row(
      children: [
        Text('$label: ', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
        Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color))),
      ],
    );
  }
}

class CalendarPatternSection extends StatelessWidget {
  final Map<String, String> dateStatusMap;
  final DateTime start;
  final DateTime end;
  final String? title;
  final Widget? trailing;
  const CalendarPatternSection({Key? key, required this.dateStatusMap, required this.start, required this.end, this.title, this.trailing}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    // Sunday(1)..Saturday(7) — DateTime(2000,1,2) is a Sunday, used as an anchor to derive locale weekday abbreviations in Sun-first order.
    final weekdayLabels = List.generate(7, (i) => DateFormat.E(locale).format(DateTime(2000, 1, 2 + i)));
    final cells = buildCalendarCells(dateStatusMap, start, end, langCode: locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title ?? l10n.reportWidgetsAttendancePatternTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 8),
        _legend(l10n),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
          child: Column(
            children: [
              Row(
                children: weekdayLabels
                    .map((w) => Expanded(
                          child: Center(
                            child: Text(w, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant))),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cells.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6),
                itemBuilder: (context, i) {
                  final c = cells[i];
                  if (c.isPadding) return const SizedBox.shrink();
                  Color bg = AppConstants.outlineVariant;
                  Color fg = AppConstants.onSurfaceVariant;
                  if (c.status == 'present') {
                    bg = AppConstants.emerald;
                    fg = Colors.white;
                  } else if (c.status == 'absent') {
                    bg = AppConstants.error;
                    fg = Colors.white;
                  }
                  return Tooltip(
                    message: c.dateStr,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                      child: Text('${c.dayNum}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legend(AppLocalizations l10n) {
    Widget dot(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
          ],
        );
    return Wrap(spacing: 12, children: [dot(AppConstants.emerald, l10n.teacherReportsPresentWord), dot(AppConstants.error, l10n.teacherReportsAbsentWord), dot(AppConstants.outlineVariant, l10n.teacherReportsNoRecordWord)]);
  }
}

// A compact preset-dropdown + optional custom start/end date pickers, shared
// by both the student and teacher/admin filter bars. Calendar-only, per the
// app's no-manual-date-typing convention (uses showDatePicker).
class ReportPeriodFilter extends StatelessWidget {
  final List<DatePreset> presets;
  final String selectedPreset;
  final ValueChanged<String> onPresetChanged;
  final DateTime startDate;
  final DateTime endDate;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;
  final DateTime? minDate;
  const ReportPeriodFilter({
    Key? key,
    required this.presets,
    required this.selectedPreset,
    required this.onPresetChanged,
    required this.startDate,
    required this.endDate,
    required this.onStartChanged,
    required this.onEndChanged,
    this.minDate,
  }) : super(key: key);

  Future<void> _pick(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? startDate : endDate,
      firstDate: minDate ?? DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    if (isStart) {
      onStartChanged(picked);
    } else {
      onEndChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(l10n.reportWidgetsPeriodLabel),
        _dropdownBox(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedPreset,
              isExpanded: true,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
              items: presets.map((p) => DropdownMenuItem(value: p.value, child: Text(p.label))).toList(),
              onChanged: (v) {
                if (v != null) onPresetChanged(v);
              },
            ),
          ),
        ),
        if (selectedPreset == 'custom') ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label(l10n.resultsFrom),
                    _dateBox(context, dmyDate(startDate), () => _pick(context, true)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label(l10n.resultsTo),
                    _dateBox(context, dmyDate(endDate), () => _pick(context, false)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text.toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
      );

  Widget _dropdownBox({required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6))),
        child: child,
      );

  Widget _dateBox(BuildContext context, String text, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6))),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 13, color: AppConstants.primary),
              const SizedBox(width: 6),
              Text(text, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            ],
          ),
        ),
      );
}

// A compact "All Subjects" + real subject-list dropdown, shared by the
// Performance Reports and Grades & Results screens.
class SubjectFilter extends StatelessWidget {
  final List<String> subjects;
  final String selected;
  final ValueChanged<String> onChanged;
  const SubjectFilter({Key? key, required this.subjects, required this.selected, required this.onChanged}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(l10n.teacherReportsSubjectLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6))),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selected,
              isExpanded: true,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
              items: [
                DropdownMenuItem(value: 'All', child: Text(l10n.reportWidgetsAllSubjects)),
                ...subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))),
              ],
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

// Test-results summary for the Performance Reports screen — stat row +
// compact list of individual test rows, reusing IndividualTestRow /
// averagePercentage from report_utils.dart.
class TestResultsSection extends StatelessWidget {
  final List<IndividualTestRow> rows;
  final String subjectLabel;
  const TestResultsSection({Key? key, required this.rows, this.subjectLabel = ''}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totalTests = rows.length;
    final avg = averagePercentage(rows);
    final highest = rows.isEmpty ? 0.0 : rows.map((r) => r.percentage).reduce((a, b) => a > b ? a : b);
    final passRate = totalTests > 0 ? roundToOneDecimal(rows.where((r) => r.percentage >= 50).length / totalTests * 100) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.teacherReportsTestResultsHeading, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            ReportStatCard(label: l10n.resultsTotalTests, value: '$totalTests', icon: Icons.quiz_rounded, color: AppConstants.primary),
            ReportStatCard(label: l10n.teacherReportsColAverageScore, value: '$avg%', icon: Icons.analytics_rounded, color: AppConstants.primary),
            ReportStatCard(label: l10n.reportWidgetsHighestScore, value: '$highest%', icon: Icons.military_tech_rounded, color: AppConstants.emerald),
            ReportStatCard(label: l10n.reportWidgetsPassRate, value: '$passRate%', icon: Icons.check_circle_rounded, color: AppConstants.primary),
          ],
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
            child: Center(
              child: Text(
                l10n.reportWidgetsNoTestResultsPeriod(subjectLabel.isNotEmpty ? l10n.reportWidgetsInSubjectSuffix(subjectLabel) : ''),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
              ),
            ),
          )
        else
          ...rows.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.testTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                          const SizedBox(height: 2),
                          Text('${r.subject} • ${r.testDate}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                    ),
                    Text('${r.percentage}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: r.percentage < 50 ? AppConstants.error : AppConstants.primary))),
                  ],
                ),
              )),
      ],
    );
  }
}
