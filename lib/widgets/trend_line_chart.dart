import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';

class TrendSeries {
  final String label;
  final Color color;
  final List<double> values; // 0-100
  final bool dashed;

  const TrendSeries({required this.label, required this.color, required this.values, this.dashed = false});
}

// Simple multi-line trend chart (0-100 scale) with interactive touch & hold scrubbing.
class TrendLineChart extends StatefulWidget {
  final List<TrendSeries> series;
  final List<String> xLabels;
  final double height;

  const TrendLineChart({
    Key? key,
    required this.series,
    required this.xLabels,
    this.height = 150,
  }) : super(key: key);

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart> {
  int? _heldIndex;

  void _handleHold(Offset localPosition, double totalWidth) {
    final maxPoints = widget.series.isNotEmpty
        ? widget.series.map((s) => s.values.length).reduce((a, b) => a > b ? a : b)
        : widget.xLabels.length;

    if (maxPoints <= 1 || totalWidth <= 0) return;

    final step = totalWidth / (maxPoints - 1);
    final index = (localPosition.dx / step).round().clamp(0, maxPoints - 1);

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
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onLongPressStart: (d) => _handleHold(d.localPosition, constraints.maxWidth),
          onLongPressMoveUpdate: (d) => _handleHold(d.localPosition, constraints.maxWidth),
          onLongPressEnd: (_) => _clearHold(),
          onLongPressCancel: () => _clearHold(),
          behavior: HitTestBehavior.opaque,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Floating tooltip pill when held, otherwise normal series legend
              if (_heldIndex != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppConstants.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppConstants.primary.withOpacity(0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        if (_heldIndex! < widget.xLabels.length)
                          Text(
                            widget.xLabels[_heldIndex!],
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppConstants.onSurface,
                            ),
                          ),
                        ...widget.series.map((s) {
                          if (_heldIndex! >= s.values.length) return const SizedBox.shrink();
                          final val = s.values[_heldIndex!];
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 7, height: 7, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Text(
                                '${s.label}: ${val.toStringAsFixed(0)}%',
                                style: GoogleFonts.inter(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: s.color,
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                )
              else if (widget.series.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Wrap(
                    spacing: 12,
                    children: widget.series
                        .map((s) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 8, height: 8, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                                const SizedBox(width: 4),
                                Text(s.label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                              ],
                            ))
                        .toList(),
                  ),
                ),
              SizedBox(
                height: widget.height,
                width: double.infinity,
                child: CustomPaint(
                  size: Size(constraints.maxWidth, widget.height),
                  painter: _TrendPainter(
                    series: widget.series,
                    heldIndex: _heldIndex,
                  ),
                ),
              ),
              const SizedBox(height: 6.0),
              Row(
                children: widget.xLabels.asMap().entries
                    .map((entry) {
                      final isHeld = _heldIndex == entry.key;
                      return Expanded(
                        child: Text(
                          entry.value,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            textStyle: TextStyle(
                              fontSize: isHeld ? 10.0 : 9.5,
                              fontWeight: isHeld ? FontWeight.w900 : FontWeight.w800,
                              color: isHeld ? AppConstants.primary : AppConstants.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    })
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<TrendSeries> series;
  final int? heldIndex;

  _TrendPainter({required this.series, this.heldIndex});

  @override
  void paint(Canvas canvas, Size size) {
    // Grid lines
    final gridPaint = Paint()
      ..color = AppConstants.outlineVariant.withOpacity(0.25)
      ..strokeWidth = 1;
    for (final frac in [0.0, 0.5, 1.0]) {
      final y = size.height * (1 - frac);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (final s in series) {
      if (s.values.isEmpty) continue;
      final step = s.values.length > 1 ? size.width / (s.values.length - 1) : 0.0;
      final points = <Offset>[];
      for (int i = 0; i < s.values.length; i++) {
        final x = i * step;
        final y = size.height * (1 - (s.values[i].clamp(0, 100) / 100));
        points.add(Offset(x, y));
      }

      final linePaint = Paint()
        ..color = s.color
        ..strokeWidth = s.dashed ? 2 : 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (s.dashed) {
        _drawDashedPath(canvas, points, linePaint);
      } else {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final p in points.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, linePaint);
      }

      final dotPaint = Paint()..color = s.color;
      for (final p in points) {
        canvas.drawCircle(p, s.dashed ? 2.5 : 3.5, dotPaint);
      }
    }

    // Draw vertical scrubber line & active point highlights if held
    if (heldIndex != null && series.isNotEmpty) {
      final maxPoints = series.map((s) => s.values.length).reduce((a, b) => a > b ? a : b);
      if (heldIndex! < maxPoints) {
        final step = maxPoints > 1 ? size.width / (maxPoints - 1) : 0.0;
        final cursorX = heldIndex! * step;

        final cursorPaint = Paint()
          ..color = AppConstants.primary.withOpacity(0.65)
          ..strokeWidth = 1.5;
        _drawDashedVerticalLine(canvas, cursorX, 0, size.height, cursorPaint);

        for (final s in series) {
          if (heldIndex! < s.values.length) {
            final y = size.height * (1 - (s.values[heldIndex!].clamp(0, 100) / 100));
            final pt = Offset(cursorX, y);

            // Halo glow
            canvas.drawCircle(pt, 7.5, Paint()..color = s.color.withOpacity(0.35));
            // White ring
            canvas.drawCircle(pt, 5.0, Paint()..color = Colors.white);
            // Core dot
            canvas.drawCircle(pt, 3.5, Paint()..color = s.color);
          }
        }
      }
    }
  }

  void _drawDashedVerticalLine(Canvas canvas, double x, double startY, double endY, Paint paint) {
    const dash = 4.0, gap = 4.0;
    double y = startY;
    while (y < endY) {
      final nextY = (y + dash).clamp(startY, endY);
      canvas.drawLine(Offset(x, y), Offset(x, nextY), paint);
      y += dash + gap;
    }
  }

  void _drawDashedPath(Canvas canvas, List<Offset> points, Paint paint) {
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (int i = 0; i < points.length - 1; i++) {
      final start = points[i];
      final end = points[i + 1];
      final segmentLength = (end - start).distance;
      if (segmentLength == 0) continue;
      final direction = (end - start) / segmentLength;
      double covered = 0;
      while (covered < segmentLength) {
        final dashEnd = (covered + dashWidth).clamp(0, segmentLength);
        canvas.drawLine(start + direction * covered, start + direction * dashEnd.toDouble(), paint);
        covered += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) => true;
}
