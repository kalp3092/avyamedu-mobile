import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

const _kColors = [
  Color(0xFF3525CD),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFFEF4444),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFF06B6D4),
  Color(0xFF84CC16),
];

class RadarPoint {
  final String label;
  final double value; // 0–100

  const RadarPoint(this.label, this.value);
}

// Spider / radar chart — mirrors SubjectMasteryRadar.jsx from the web app.
class RadarChart extends StatelessWidget {
  final List<RadarPoint> points;
  final double size;
  final bool showLegend;

  const RadarChart({
    Key? key,
    required this.points,
    this.size = 240,
    this.showLegend = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (points.isEmpty) {
      return SizedBox(
        height: size,
        child: Center(
          child: Text(
            l10n?.radarNoSubjectData ?? 'No subject data available',
            style: GoogleFonts.inter(
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppConstants.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RadarPainter(points: points),
          ),
        ),
        if (showLegend) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: points.asMap().entries.map((e) {
              final color = _kColors[e.key % _kColors.length];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${e.value.label} ${e.value.value.toStringAsFixed(0)}%',
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppConstants.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<RadarPoint> points;

  _RadarPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final n = points.length;
    if (n < 3) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxR = math.min(cx, cy) * 0.62;
    const rings = 4;

    // Grid rings
    final gridPaint = Paint()
      ..color = AppConstants.outlineVariant.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int r = 1; r <= rings; r++) {
      final frac = r / rings;
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = (2 * math.pi * i / n) - math.pi / 2;
        final x = cx + math.cos(angle) * maxR * frac;
        final y = cy + math.sin(angle) * maxR * frac;
        if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Spoke lines
    for (int i = 0; i < n; i++) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + math.cos(angle) * maxR, cy + math.sin(angle) * maxR),
        gridPaint,
      );
    }

    // Data polygon
    final fillPaint = Paint()
      ..color = AppConstants.primary.withOpacity(0.15)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = AppConstants.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final dataPath = Path();
    for (int i = 0; i < n; i++) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final frac = (points[i].value / 100).clamp(0.0, 1.0);
      final x = cx + math.cos(angle) * maxR * frac;
      final y = cy + math.sin(angle) * maxR * frac;
      if (i == 0) dataPath.moveTo(x, y); else dataPath.lineTo(x, y);
    }
    dataPath.close();
    canvas.drawPath(dataPath, fillPaint);
    canvas.drawPath(dataPath, linePaint);

    // Dots at each vertex (colored per point)
    for (int i = 0; i < n; i++) {
      final color = _kColors[i % _kColors.length];
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final frac = (points[i].value / 100).clamp(0.0, 1.0);
      final x = cx + math.cos(angle) * maxR * frac;
      final y = cy + math.sin(angle) * maxR * frac;
      canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = color);
    }

    // Axis labels
    for (int i = 0; i < n; i++) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final labelR = maxR + 18;
      final lx = cx + math.cos(angle) * labelR;
      final ly = cy + math.sin(angle) * labelR;

      final tp = _buildTextPainter(points[i].label);
      tp.layout(maxWidth: 70);
      tp.paint(canvas, Offset(lx - tp.width / 2, ly - tp.height / 2));
    }
  }

  TextPainter _buildTextPainter(String text) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: AppConstants.onSurfaceVariant,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.points != points;
}
