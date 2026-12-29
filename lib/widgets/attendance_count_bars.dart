import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

// Two-bar chart showing present vs absent counts — mirrors AttendanceCountBars.jsx.
class AttendanceCountBars extends StatelessWidget {
  final int present;
  final int absent;
  final double height;

  const AttendanceCountBars({
    Key? key,
    required this.present,
    required this.absent,
    this.height = 140,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final total = (present + absent).clamp(1, 99999);
    final presentFrac = present / total;
    final absentFrac = absent / total;
    const barMaxH = 0.78;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Bar(label: l10n?.teacherReportsPresentWord ?? 'Present', value: present, fraction: presentFrac * barMaxH, color: AppConstants.emerald, labelBg: const Color(0xFFD1FAE5), labelFg: const Color(0xFF065F46)),
                const SizedBox(width: 16),
                _Bar(label: l10n?.teacherReportsAbsentWord ?? 'Absent', value: absent, fraction: absentFrac * barMaxH, color: AppConstants.error, labelBg: const Color(0xFFFFE4E6), labelFg: const Color(0xFF9F1239)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(height: 1, color: AppConstants.outlineVariant.withOpacity(0.3)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final int value;
  final double fraction;
  final Color color;
  final Color labelBg;
  final Color labelFg;

  const _Bar({required this.label, required this.value, required this.fraction, required this.color, required this.labelBg, required this.labelFg});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final barH = (constraints.maxHeight * fraction).clamp(4.0, constraints.maxHeight - 28);
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Value badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: labelBg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  '$value',
                  style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: labelFg)),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: barH,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant)),
              ),
            ],
          );
        },
      ),
    );
  }
}
