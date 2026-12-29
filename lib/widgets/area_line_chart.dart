import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

class AreaSeries {
  final String label;
  final Color color;
  final List<double> values; // 0–100
  final bool dashed;
  final bool filled;

  const AreaSeries({
    required this.label,
    required this.color,
    required this.values,
    this.dashed = false,
    this.filled = false,
  });
}

// Area line chart with interactive touch & hold scrubbing.
// Smooth monotone curves, Y-axis labels, dashed grid, target line label,
// and on-hold crosshair tooltip.
class AreaLineChart extends StatefulWidget {
  final List<AreaSeries> series;
  final List<String> xLabels;
  final double height;
  final double? targetLine;

  const AreaLineChart({
    Key? key,
    required this.series,
    required this.xLabels,
    this.height = 180,
    this.targetLine,
  }) : super(key: key);

  @override
  State<AreaLineChart> createState() => _AreaLineChartState();
}

class _AreaLineChartState extends State<AreaLineChart> {
  int? _heldIndex;

  static const double _leftPad = 36;
  static const double _rightPad = 8;

  void _handleHold(Offset localPosition, double totalWidth) {
    final plotLeft = _leftPad;
    final plotRight = totalWidth - _rightPad;
    final plotW = plotRight - plotLeft;

    final maxPoints = widget.series.isNotEmpty
        ? widget.series.map((s) => s.values.length).reduce((a, b) => a > b ? a : b)
        : widget.xLabels.length;

    if (maxPoints <= 1 || plotW <= 0) return;

    final step = plotW / (maxPoints - 1);
    final relativeX = localPosition.dx - plotLeft;
    final index = (relativeX / step).round().clamp(0, maxPoints - 1);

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
    if (widget.series.isEmpty || widget.series.every((s) => s.values.isEmpty)) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            l10n?.commonNoDataAvailable ?? 'No data available',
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
              // Tooltip banner if held, otherwise normal legend
              if (_heldIndex != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppConstants.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppConstants.primary.withOpacity(0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 8,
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
                              fontSize: 10.5,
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
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${s.label}: ${val.toStringAsFixed(0)}%',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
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
              else
                // Legend — top center with circle icons, matching web layout
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 4,
                    children: widget.series
                        .map((s) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  s.label,
                                  style: GoogleFonts.inter(
                                    textStyle: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppConstants.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ))
                        .toList(),
                  ),
                ),
              SizedBox(
                height: widget.height,
                child: CustomPaint(
                  size: Size(constraints.maxWidth, widget.height),
                  painter: _AreaPainter(
                    series: widget.series,
                    xLabels: widget.xLabels,
                    targetLine: widget.targetLine,
                    targetLabel: widget.targetLine != null
                        ? (l10n?.areaChartTarget(widget.targetLine!.toInt()) ?? 'Target (${widget.targetLine!.toInt()}%)')
                        : null,
                    heldIndex: _heldIndex,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AreaPainter extends CustomPainter {
  final List<AreaSeries> series;
  final List<String> xLabels;
  final double? targetLine;
  final String? targetLabel;
  final int? heldIndex;

  static const double _leftPad = 36;
  static const double _bottomPad = 20;
  static const double _topPad = 10;
  static const double _rightPad = 8;

  _AreaPainter({
    required this.series,
    required this.xLabels,
    this.targetLine,
    this.targetLabel,
    this.heldIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final plotLeft = _leftPad;
    final plotRight = size.width - _rightPad;
    final plotTop = _topPad;
    final plotBottom = size.height - _bottomPad;
    final plotW = plotRight - plotLeft;
    final plotH = plotBottom - plotTop;

    final textStyle = GoogleFonts.inter(
      textStyle: const TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w500,
        color: Color(0xFF94A3B8),
      ),
    );

    // Dashed horizontal grid lines + Y-axis labels (0, 25, 50, 75, 100)
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (final frac in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = plotBottom - plotH * frac;
      _drawDashLine(canvas, Offset(plotLeft, y), Offset(plotRight, y), gridPaint);
      final label = '${(frac * 100).toInt()}%';
      final tp = TextPainter(
        text: TextSpan(text: label, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // X-axis labels
    if (xLabels.isNotEmpty) {
      final step = xLabels.length > 1 ? plotW / (xLabels.length - 1) : 0.0;
      for (int i = 0; i < xLabels.length; i++) {
        final isHeld = heldIndex == i;
        final tp = TextPainter(
          text: TextSpan(
            text: xLabels[i],
            style: isHeld
                ? GoogleFonts.inter(
                    textStyle: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppConstants.primary,
                    ),
                  )
                : textStyle,
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: step > 0 ? step : plotW);
        final x = plotLeft + i * step - tp.width / 2;
        tp.paint(canvas, Offset(x.clamp(0, size.width - tp.width), plotBottom + 4));
      }
    }

    // Target line with label
    if (targetLine != null) {
      final ty = plotBottom - plotH * (targetLine! / 100).clamp(0, 1);
      final targetPaint = Paint()
        ..color = AppConstants.emerald.withOpacity(0.8)
        ..strokeWidth = 1.5;
      _drawDashLine(canvas, Offset(plotLeft, ty), Offset(plotRight, ty), targetPaint);
      final labelTp = TextPainter(
        text: TextSpan(
          text: targetLabel ?? 'Target (${targetLine!.toInt()}%)',
          style: GoogleFonts.inter(
            textStyle: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: AppConstants.emerald,
            ),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelTp.paint(canvas, Offset(plotRight - labelTp.width - 4, ty - labelTp.height - 2));
    }

    // Draw gradient fills first (behind lines)
    for (final s in series) {
      _drawFill(canvas, s, plotLeft, plotTop, plotW, plotH, plotBottom);
    }

    // Draw lines
    for (final s in series) {
      _drawLine(canvas, s, plotLeft, plotTop, plotW, plotH, plotBottom);
    }

    // Draw dots
    for (final s in series) {
      _drawDots(canvas, s, plotLeft, plotTop, plotW, plotH, plotBottom);
    }

    // Draw vertical scrubber cursor & glowing points when held
    if (heldIndex != null && series.isNotEmpty) {
      final maxPoints = series.map((s) => s.values.length).reduce((a, b) => a > b ? a : b);
      if (heldIndex! < maxPoints) {
        final step = maxPoints > 1 ? plotW / (maxPoints - 1) : 0.0;
        final cursorX = plotLeft + heldIndex! * step;

        // Scrubber line
        final cursorPaint = Paint()
          ..color = AppConstants.primary.withOpacity(0.7)
          ..strokeWidth = 1.5;
        _drawDashLine(canvas, Offset(cursorX, plotTop), Offset(cursorX, plotBottom), cursorPaint);

        // Highlight point circles on each series
        for (final s in series) {
          if (heldIndex! < s.values.length) {
            final y = plotBottom - plotH * (s.values[heldIndex!].clamp(0, 100) / 100);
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

  List<Offset> _getPoints(AreaSeries s, double plotLeft, double plotTop, double plotW, double plotH, double plotBottom) {
    if (s.values.isEmpty) return [];
    final step = s.values.length > 1 ? plotW / (s.values.length - 1) : 0.0;
    return List.generate(s.values.length, (i) {
      final x = plotLeft + i * step;
      final y = plotBottom - plotH * (s.values[i].clamp(0, 100) / 100);
      return Offset(x, y);
    });
  }

  Path _smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final dx = (pts[i + 1].dx - pts[i].dx) / 3;
      final cp1 = Offset(pts[i].dx + dx, pts[i].dy);
      final cp2 = Offset(pts[i + 1].dx - dx, pts[i + 1].dy);
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pts[i + 1].dx, pts[i + 1].dy);
    }
    return path;
  }

  void _drawFill(Canvas canvas, AreaSeries s, double plotLeft, double plotTop, double plotW, double plotH, double plotBottom) {
    final pts = _getPoints(s, plotLeft, plotTop, plotW, plotH, plotBottom);
    if (pts.isEmpty) return;

    final linePath = _smoothPath(pts);
    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, plotBottom)
      ..lineTo(pts.first.dx, plotBottom)
      ..close();

    final topOpacity = s.filled ? 0.3 : 0.12;
    final fillPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, plotTop),
        Offset(0, plotBottom),
        [s.color.withOpacity(topOpacity), s.color.withOpacity(0.0)],
      )
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);
  }

  void _drawLine(Canvas canvas, AreaSeries s, double plotLeft, double plotTop, double plotW, double plotH, double plotBottom) {
    final pts = _getPoints(s, plotLeft, plotTop, plotW, plotH, plotBottom);
    if (pts.length < 2) return;

    final linePaint = Paint()
      ..color = s.color
      ..strokeWidth = s.filled ? 3.0 : 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (s.dashed) {
      for (int i = 0; i < pts.length - 1; i++) {
        _drawDashLine(canvas, pts[i], pts[i + 1], linePaint);
      }
    } else {
      canvas.drawPath(_smoothPath(pts), linePaint);
    }
  }

  void _drawDots(Canvas canvas, AreaSeries s, double plotLeft, double plotTop, double plotW, double plotH, double plotBottom) {
    final pts = _getPoints(s, plotLeft, plotTop, plotW, plotH, plotBottom);
    final dotPaint = Paint()..color = s.color;
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final r = s.dashed ? 2.5 : 3.5;
    for (final p in pts) {
      canvas.drawCircle(p, r + 1.5, borderPaint);
      canvas.drawCircle(p, r, dotPaint);
    }
  }

  void _drawDashLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dash = 4.0, gap = 4.0;
    final len = (end - start).distance;
    if (len == 0) return;
    final dir = (end - start) / len;
    double covered = 0;
    while (covered < len) {
      final de = (covered + dash).clamp(0.0, len);
      canvas.drawLine(start + dir * covered, start + dir * de, paint);
      covered += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter old) => true;
}
