import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';

const _dayLabelsEn = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
const _dayLabelsGu = ['રવિ', 'સોમ', 'મંગળ', 'બુધ', 'ગુરુ', 'શુક્ર', 'શનિ'];
const _monthNamesEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
const _monthNamesGu = [
  'જાન્યુ', 'ફેબ્રુ', 'માર્ચ', 'એપ્રિલ', 'મે', 'જૂન',
  'જુલાઈ', 'ઓગસ્ટ', 'સપ્ટે', 'ઓક્ટો', 'નવે', 'ડિસે'
];

bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// The Sunday-Saturday week containing [ref].
List<DateTime> weekDaysFor(DateTime ref) {
  final sunday = DateTime(ref.year, ref.month, ref.day).subtract(Duration(days: ref.weekday % 7));
  return List.generate(7, (i) => DateTime(sunday.year, sunday.month, sunday.day + i));
}

// Mirrors the web app's mobile "week strip" attendance/schedule calendar
// (see TeacherAttendance.jsx's `lg:hidden` week view) — a horizontal 7-day
// strip with prev/next-week navigation, used instead of a full month grid.
class WeekStripCalendar extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  // Optional per-day indicator dot color (e.g. "has a lecture" or an attendance status); null = no dot.
  final Color? Function(DateTime day)? dotColorForDay;
  // Shrinks the strip for screens tight on vertical space (e.g. the teacher
  // Student Attendance list, which already has its own filter chips/search
  // stacked above the roster). Other call sites keep the full-size default.
  final bool compact;

  const WeekStripCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.dotColorForDay,
    this.compact = false,
  });

  String _rangeLabel(List<DateTime> week, String langCode) {
    final start = week.first;
    final end = week.last;
    final months = langCode == 'gu' ? _monthNamesGu : _monthNamesEn;
    if (start.month == end.month) {
      return '${months[start.month - 1]} ${start.day} - ${end.day}, ${end.year}';
    }
    return '${months[start.month - 1]} ${start.day} - ${months[end.month - 1]} ${end.day}, ${end.year}';
  }

  @override
  Widget build(BuildContext context) {
    final week = weekDaysFor(selectedDate);
    final today = DateTime.now();
    final langCode = Localizations.localeOf(context).languageCode;
    final dayLabels = langCode == 'gu' ? _dayLabelsGu : _dayLabelsEn;

    final outerPadding = compact ? AppConstants.spaceMd / 2 : AppConstants.spaceMd;
    final headerGap = compact ? AppConstants.spaceSm / 2 : AppConstants.spaceSm;
    final cellHeight = compact ? 32.0 : 56.0;
    final dayLabelSize = compact ? 7.5 : 8.5;
    final dayNumberSize = compact ? 11.0 : 13.0;
    final innerGap = compact ? 2.0 : 3.0;

    return Container(
      padding: EdgeInsets.all(outerPadding),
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
              Text(
                _rangeLabel(week, langCode),
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppConstants.onSurface, letterSpacing: 0.2)),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 20),
                    color: AppConstants.onSurface,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => onDateSelected(selectedDate.subtract(const Duration(days: 7))),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 20),
                    color: AppConstants.onSurface,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => onDateSelected(selectedDate.add(const Duration(days: 7))),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: headerGap),
          Row(
            children: week.map((day) {
              final isSelected = _isSameDay(day, selectedDate);
              final isToday = _isSameDay(day, today);
              final dot = dotColorForDay?.call(day);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GestureDetector(
                    onTap: () => onDateSelected(day),
                    child: Container(
                      height: cellHeight,
                      decoration: BoxDecoration(
                        gradient: isSelected ? const LinearGradient(colors: [AppConstants.heroGradientStart, AppConstants.heroGradientEnd], begin: Alignment.topCenter, end: Alignment.bottomCenter) : null,
                        color: isSelected ? null : (isToday ? AppConstants.primary.withOpacity(0.08) : Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayLabels[day.weekday % 7],
                            style: GoogleFonts.inter(textStyle: TextStyle(fontSize: dayLabelSize, fontWeight: FontWeight.w800, color: isSelected ? Colors.white70 : AppConstants.outline)),
                          ),
                          SizedBox(height: innerGap),
                          Text(
                            '${day.day}',
                            style: GoogleFonts.inter(textStyle: TextStyle(fontSize: dayNumberSize, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppConstants.onSurface)),
                          ),
                          if (dot != null)
                            Container(
                              margin: const EdgeInsets.only(top: 3),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(color: isSelected ? Colors.white : dot, shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
