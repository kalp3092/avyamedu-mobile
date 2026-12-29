import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

class ExplodedSlice {
  final String name;
  final double value; // 0–100
  final Color color;
  const ExplodedSlice({required this.name, required this.value, required this.color});
}

// Exploded pie chart with interactive touch & hold inspection.
class ExplodedPieChart extends StatefulWidget {
  final List<ExplodedSlice> slices;
  final double size;

  const ExplodedPieChart({Key? key, required this.slices, this.size = 260}) : super(key: key);

  @override
  State<ExplodedPieChart> createState() => _ExplodedPieChartState();
}

class _ExplodedPieChartState extends State<ExplodedPieChart> {
  int? _heldIndex;

  void _handleHold(Offset localPosition) {
    if (widget.slices.isEmpty) return;

    final cx = widget.size / 2;
    final cy = widget.size / 2;
    final dx = localPosition.dx - cx;
    final dy = localPosition.dy - cy;

    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 8 || dist > widget.size * 0.6) {
      _clearHold();
      return;
    }

    // Angle starting from top (-pi / 2), normalized to [0, 2*pi)
    double angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    final n = widget.slices.length;
    final sweepAngle = 2 * math.pi / n;
    final index = (angle / sweepAngle).floor().clamp(0, n - 1);

    if (_heldIndex != index) {
      HapticFeedback.selectionClick();
      setState(() {
        _heldIndex = index;
      });
    }
  }

  void _clearHold() {
    if (_heldIndex != null) {
      setState(() {
        _heldIndex = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (widget.slices.isEmpty || widget.slices.every((s) => s.value == 0)) {
      return SizedBox(
        height: widget.size,
        child: Center(
          child: Text(
            l10n?.commonNoDataYet ?? 'No data yet',
            style: GoogleFonts.inter(
              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onLongPressStart: (d) => _handleHold(d.localPosition),
      onLongPressMoveUpdate: (d) => _handleHold(d.localPosition),
      onLongPressEnd: (_) => _clearHold(),
      onLongPressCancel: () => _clearHold(),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _ExplodedPiePainter(
            slices: widget.slices,
            heldIndex: _heldIndex,
          ),
        ),
      ),
    );
  }
}

class _ExplodedPiePainter extends CustomPainter {
  final List<ExplodedSlice> slices;
  final int? heldIndex;

  _ExplodedPiePainter({required this.slices, this.heldIndex});

  static const double _baseExplode = 14.0;
  static const double _innerRadius = 0.0;
  static const double _calloutLine = 26.0;
  static const double _dotR = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxOuterRadius = math.min(cx, cy) * 0.52;

    final n = slices.length;
    final sweepAngle = 2 * math.pi / n;

    // Draw slices
    for (int i = 0; i < n; i++) {
      final s = slices[i];
      final isHeld = heldIndex == i;
      final startAngle = i * sweepAngle - math.pi / 2;
      final endAngle = startAngle + sweepAngle;
      final midAngle = startAngle + sweepAngle / 2;

      final outerR = _radiusForValue(s.value, maxOuterRadius) + (isHeld ? 6 : 0);
      final explodeDist = _baseExplode + (isHeld ? 8 : 0);

      // Exploded center offset
      final ex = cx + explodeDist * math.cos(midAngle);
      final ey = cy + explodeDist * math.sin(midAngle);

      final path = _buildSlicePath(ex, ey, _innerRadius, outerR, startAngle, endAngle);

      final sliceColor = (heldIndex != null && !isHeld) ? s.color.withOpacity(0.4) : s.color;
      final fillPaint = Paint()..color = sliceColor..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);

      // Separator stroke
      final strokePaint = Paint()
        ..color = isHeld ? Colors.white : Colors.white.withOpacity(0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHeld ? 3.5 : 2.5;
      canvas.drawPath(path, strokePaint);
    }

    // Draw callout labels on top
    for (int i = 0; i < n; i++) {
      final s = slices[i];
      final isHeld = heldIndex == i;
      final startAngle = i * sweepAngle - math.pi / 2;
      final midAngle = startAngle + sweepAngle / 2;
      final outerR = _radiusForValue(s.value, maxOuterRadius) + (isHeld ? 6 : 0);
      final explodeDist = _baseExplode + (isHeld ? 8 : 0);

      final ex = cx + explodeDist * math.cos(midAngle);
      final ey = cy + explodeDist * math.sin(midAngle);

      _drawCallout(canvas, s, ex, ey, outerR, midAngle, isHeld);
    }
  }

  double _radiusForValue(double value, double maxR) {
    final minR = maxR * 0.42;
    final pct = value.clamp(0, 100) / 100;
    return minR + pct * (maxR - minR);
  }

  Path _buildSlicePath(double cx, double cy, double innerR, double outerR, double startAngle, double endAngle) {
    final path = Path();
    if (innerR > 0) {
      path.moveTo(cx + innerR * math.cos(startAngle), cy + innerR * math.sin(startAngle));
      path.lineTo(cx + outerR * math.cos(startAngle), cy + outerR * math.sin(startAngle));
    } else {
      path.moveTo(cx, cy);
      path.lineTo(cx + outerR * math.cos(startAngle), cy + outerR * math.sin(startAngle));
    }

    final outerRect = Rect.fromCircle(center: Offset(cx, cy), radius: outerR);
    path.arcTo(outerRect, startAngle, endAngle - startAngle, false);

    if (innerR > 0) {
      path.lineTo(cx + innerR * math.cos(endAngle), cy + innerR * math.sin(endAngle));
      final innerRect = Rect.fromCircle(center: Offset(cx, cy), radius: innerR);
      path.arcTo(innerRect, endAngle, startAngle - endAngle, false);
    } else {
      path.lineTo(cx, cy);
    }
    path.close();
    return path;
  }

  void _drawCallout(Canvas canvas, ExplodedSlice s, double ex, double ey, double outerR, double midAngle, bool isHeld) {
    final cos = math.cos(midAngle);
    final sin = math.sin(midAngle);

    final dotX = ex + outerR * 0.68 * cos;
    final dotY = ey + outerR * 0.68 * sin;
    canvas.drawCircle(Offset(dotX, dotY), isHeld ? _dotR + 1.5 : _dotR, Paint()..color = Colors.white);

    final lineStartX = ex + (outerR + 2) * cos;
    final lineStartY = ey + (outerR + 2) * sin;
    final lineEndX = ex + (outerR + _calloutLine) * cos;
    final lineEndY = ey + (outerR + _calloutLine) * sin;

    canvas.drawLine(
      Offset(lineStartX, lineStartY),
      Offset(lineEndX, lineEndY),
      Paint()
        ..color = isHeld ? s.color : s.color.withOpacity(heldIndex != null ? 0.4 : 1.0)
        ..strokeWidth = isHeld ? 2.5 : 1.5
        ..strokeCap = StrokeCap.round,
    );

    final text = '${s.name} ${s.value.toStringAsFixed(0)}%';
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: GoogleFonts.inter(
          textStyle: TextStyle(
            fontSize: isHeld ? 10.5 : 9.0,
            fontWeight: isHeld ? FontWeight.w900 : FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final badgePadH = isHeld ? 10.0 : 8.0;
    final badgePadV = isHeld ? 4.0 : 3.0;
    final badgeW = math.max(48.0, tp.width + badgePadH * 2);
    final badgeH = isHeld ? 24.0 : 20.0;
    final rectX = cos >= 0 ? lineEndX : lineEndX - badgeW;
    final rectY = lineEndY - badgeH / 2;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rectX, rectY, badgeW, badgeH),
      Radius.circular(isHeld ? 12 : 10),
    );

    final badgeColor = (heldIndex != null && !isHeld) ? s.color.withOpacity(0.4) : s.color;
    canvas.drawRRect(rrect, Paint()..color = badgeColor);

    if (isHeld) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    tp.paint(canvas, Offset(rectX + (badgeW - tp.width) / 2, rectY + badgePadV));
  }

  @override
  bool shouldRepaint(covariant _ExplodedPiePainter old) => true;
}
