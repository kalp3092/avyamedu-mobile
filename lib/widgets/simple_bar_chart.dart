import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

class BarChartPoint {
  final String label;
  final double value;

  const BarChartPoint(this.label, this.value);
}

// Simple percentage-style bar chart (0-100) with interactive touch & hold scrubbing.
class SimpleBarChart extends StatefulWidget {
  final List<BarChartPoint> points;
  final Color barColor;
  final Color mutedBarColor;
  final int? highlightIndex;
  final double height;
  final double maxValue;

  const SimpleBarChart({
    Key? key,
    required this.points,
    this.barColor = AppConstants.primary,
    this.mutedBarColor = const Color(0xFFE2DFFF),
    this.highlightIndex,
    this.height = 140,
    this.maxValue = 100,
  }) : super(key: key);

  @override
  State<SimpleBarChart> createState() => _SimpleBarChartState();
}

class _SimpleBarChartState extends State<SimpleBarChart> {
  int? _heldIndex;

  void _handleTouch(Offset localPosition, double totalWidth) {
    if (widget.points.isEmpty || totalWidth <= 0) return;
    final barWidth = totalWidth / widget.points.length;
    final index = (localPosition.dx / barWidth).floor().clamp(0, widget.points.length - 1);
    if (_heldIndex != index) {
      HapticFeedback.selectionClick();
      setState(() {
        _heldIndex = index;
      });
    }
  }

  void _clearTouch() {
    if (_heldIndex != null) {
      setState(() {
        _heldIndex = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            l10n?.commonNoDataAvailable ?? 'No data available',
            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final activeIndex = _heldIndex ?? widget.highlightIndex;

        return GestureDetector(
          onLongPressStart: (d) => _handleTouch(d.localPosition, totalWidth),
          onLongPressMoveUpdate: (d) => _handleTouch(d.localPosition, totalWidth),
          onLongPressEnd: (_) => _clearTouch(),
          onLongPressCancel: () => _clearTouch(),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: widget.height,
            child: Column(
              children: [
                // Floating tooltip banner when held
                if (_heldIndex != null && _heldIndex! < widget.points.length)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: widget.barColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: widget.barColor.withOpacity(0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        '${widget.points[_heldIndex!].label}: ${widget.points[_heldIndex!].value.toStringAsFixed(1)}%',
                        style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, innerConstraints) {
                      const reservedForLabel = 18.0;
                      final barAreaHeight = (innerConstraints.maxHeight - reservedForLabel).clamp(0.0, innerConstraints.maxHeight);

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: widget.points.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final point = entry.value;
                          final isHeld = _heldIndex == idx;
                          final isHighlighted = activeIndex == null || activeIndex == idx;
                          final fraction = (point.value / widget.maxValue).clamp(0.0, 1.0);

                          Color effectiveColor;
                          if (_heldIndex != null) {
                            effectiveColor = isHeld ? widget.barColor : widget.mutedBarColor.withOpacity(0.5);
                          } else {
                            effectiveColor = isHighlighted ? widget.barColor : widget.mutedBarColor;
                          }

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3.5),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 150),
                                    style: GoogleFonts.inter(
                                      textStyle: TextStyle(
                                        fontSize: isHeld ? 9.5 : 8.5,
                                        fontWeight: isHeld ? FontWeight.w900 : FontWeight.w700,
                                        color: isHeld ? widget.barColor : AppConstants.onSurfaceVariant,
                                      ),
                                    ),
                                    child: Text(
                                      '${point.value.toStringAsFixed(0)}%',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    height: (barAreaHeight * fraction).clamp(2.0, barAreaHeight),
                                    decoration: BoxDecoration(
                                      color: effectiveColor,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                      boxShadow: isHeld
                                          ? [
                                              BoxShadow(
                                                color: widget.barColor.withOpacity(0.4),
                                                blurRadius: 8,
                                                offset: const Offset(0, -2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6.0),
                Container(height: 1, color: AppConstants.outlineVariant.withOpacity(0.3)),
                const SizedBox(height: 6.0),
                Row(
                  children: widget.points.asMap().entries.map((entry) {
                    final isHeld = _heldIndex == entry.key;
                    return Expanded(
                      child: Text(
                        entry.value.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          textStyle: TextStyle(
                            fontSize: isHeld ? 10.0 : 9.5,
                            fontWeight: isHeld ? FontWeight.w900 : FontWeight.w800,
                            color: isHeld ? widget.barColor : AppConstants.onSurfaceVariant,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
