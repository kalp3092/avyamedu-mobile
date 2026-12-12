import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

class PointsCard extends StatefulWidget {
  final Map<String, dynamic> attendancePoints;
  final Map<String, dynamic> testPoints;
  final int totalPoints;

  const PointsCard({
    Key? key,
    required this.attendancePoints,
    required this.testPoints,
    required this.totalPoints,
  }) : super(key: key);

  @override
  State<PointsCard> createState() => _PointsCardState();
}

class _PointsCardState extends State<PointsCard> {
  bool _showAttendance = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _showAttendance = !_showAttendance);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openDetails() {
    showDialog(
      context: context,
      builder: (_) => PointsDetailDialog(
        attendancePoints: widget.attendancePoints,
        testPoints: widget.testPoints,
        totalPoints: widget.totalPoints,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final attendanceTotal = widget.attendancePoints['total_attendance_points'] ?? 0;
    final streak = widget.attendancePoints['current_streak'] ?? 0;
    final testTotal = widget.testPoints['total_test_points'] ?? 0;
    final testCount = widget.testPoints['test_count'] ?? 0;

    final value = _showAttendance ? l10n.pointsCardPtsValue(attendanceTotal) : l10n.pointsCardPtsValue(testTotal);
    final label = _showAttendance ? l10n.pointsCardAttendanceLabel(streak) : l10n.pointsCardTestLabel(testCount);
    final icon = _showAttendance ? Icons.calendar_today : Icons.quiz;

    return GestureDetector(
      onTap: _openDetails,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3), width: 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppConstants.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppConstants.amber, size: 18),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    value,
                    key: ValueKey(value),
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.onSurface,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6.0),
                SizedBox(
                  height: 28,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      label.toUpperCase(),
                      key: ValueKey(label),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        textStyle: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.onSurfaceVariant,
                          letterSpacing: 0.4,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PointsDetailDialog extends StatelessWidget {
  final Map<String, dynamic> attendancePoints;
  final Map<String, dynamic> testPoints;
  final int totalPoints;

  const PointsDetailDialog({
    Key? key,
    required this.attendancePoints,
    required this.testPoints,
    required this.totalPoints,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final breakdown = (testPoints['breakdown'] as List?) ?? [];

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.pointsCardBreakdownTitle,
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppConstants.onSurface)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(color: AppConstants.outlineVariant.withOpacity(0.4), shape: BoxShape.circle),
                      child: const Icon(Icons.close, size: 16, color: AppConstants.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.pointsCardTotalPts(totalPoints),
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppConstants.primary)),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _section(
                        icon: Icons.calendar_today,
                        title: l10n.pointsCardAttendancePointsSection,
                        total: l10n.pointsCardPtsValue(((attendancePoints['total_attendance_points'] ?? 0) as num).toInt()),
                        children: [
                          _row(l10n.pointsCardDaysAttended, '${attendancePoints['attended_days'] ?? 0}'),
                          _row(l10n.pointsCardDailyPoints, l10n.pointsCardPtsValue(((attendancePoints['daily_points'] ?? 0) as num).toInt())),
                          _row(l10n.pointsCard15DayStreakBonuses, '${attendancePoints['completed_cycles'] ?? 0}'),
                          _row(l10n.pointsCardBonusPoints, l10n.pointsCardPtsValue(((attendancePoints['bonus_points'] ?? 0) as num).toInt())),
                          _row(l10n.pointsCardCurrentStreak, l10n.pointsCardStreakOf15(((attendancePoints['current_streak'] ?? 0) as num).toInt())),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        icon: Icons.quiz,
                        title: l10n.pointsCardTestPointsSection,
                        total: l10n.pointsCardPtsValue(((testPoints['total_test_points'] ?? 0) as num).toInt()),
                        children: breakdown.isEmpty
                            ? [
                                Text(
                                  l10n.pointsCardNoTestsYet,
                                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant)),
                                ),
                              ]
                            : breakdown
                                .map<Widget>((b) => _row(l10n.pointsCardTestRowLabel(b['test_title']?.toString() ?? '', b['subject']?.toString() ?? ''), l10n.pointsCardTestRowValue(b['percentage'].toString(), b['points'].toString())))
                                .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required IconData icon, required String title, required String total, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppConstants.background,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppConstants.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(title, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              ),
              Text(total, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, color: AppConstants.onSurfaceVariant)),
            ),
          ),
          const SizedBox(width: 6),
          Text(value, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        ],
      ),
    );
  }
}
