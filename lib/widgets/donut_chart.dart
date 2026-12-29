import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

// Donut/ring chart with interactive touch & hold inspection.
class DonutChart extends StatefulWidget {
  final double percentage;
  final double size;
  final bool showLabel;
  final String? label;

  const DonutChart({
    Key? key,
    required this.percentage,
    this.size = 140,
    this.showLabel = true,
    this.label,
  }) : super(key: key);

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart> {
  bool _isHeld = false;

  Color get _arcColor {
    if (widget.percentage >= 75) return AppConstants.emerald;
    if (widget.percentage >= 50) return AppConstants.amber;
    return AppConstants.error;
  }

  void _onHoldStart() {
    HapticFeedback.selectionClick();
    setState(() => _isHeld = true);
  }

  void _onHoldEnd() {
    if (_isHeld) {
      setState(() => _isHeld = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final effectiveLabel = widget.label ?? l10n?.studentDashAttendanceLabel ?? 'Attendance';
    final pct = widget.percentage.clamp(0.0, 100.0);
    return GestureDetector(
      onLongPressStart: (_) => _onHoldStart(),
      onLongPressEnd: (_) => _onHoldEnd(),
      onLongPressCancel: () => _onHoldEnd(),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isHeld ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _DonutPainter(
                  percentage: pct,
                  arcColor: _arcColor,
                  isHeld: _isHeld,
                ),
              ),
              if (widget.showLabel)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isHeld ? '${pct.toStringAsFixed(1)}%' : '${pct.toStringAsFixed(0)}%',
                      style: GoogleFonts.inter(
                        textStyle: TextStyle(
                          fontSize: widget.size * (_isHeld ? 0.19 : 0.18),
                          fontWeight: FontWeight.w900,
                          color: _isHeld ? _arcColor : AppConstants.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      effectiveLabel.toUpperCase(),
                      style: GoogleFonts.inter(
                        textStyle: TextStyle(
                          fontSize: widget.size * 0.075,
                          fontWeight: FontWeight.w700,
                          color: _isHeld ? _arcColor : AppConstants.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double percentage;
  final Color arcColor;
  final bool isHeld;

  const _DonutPainter({
    required this.percentage,
    required this.arcColor,
    this.isHeld = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = size.width * (isHeld ? 0.16 : 0.14);
    final radius = (size.width - strokeWidth) / 2;
    const startAngle = -math.pi / 2;

    final trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (percentage > 0) {
      canvas.drawArc(rect, startAngle, math.pi * 2 * (percentage / 100), false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.percentage != percentage || old.arcColor != arcColor || old.isHeld != isHeld;
}
