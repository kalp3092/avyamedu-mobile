import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

const _kSubjectColors = {
  'Mathematics': Color(0xFF3525CD),
  'Physics': Color(0xFF10B981),
  'Chemistry': Color(0xFFF59E0B),
  'Biology': Color(0xFFEF4444),
  'English': Color(0xFF8B5CF6),
  'Hindi': Color(0xFFEC4899),
  'History': Color(0xFF06B6D4),
  'Geography': Color(0xFF84CC16),
  'Computer Science': Color(0xFF6366F1),
  'Economics': Color(0xFF14B8A6),
};

const _kFallbackColors = [
  Color(0xFF3525CD),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFFEF4444),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFF06B6D4),
  Color(0xFF84CC16),
];

class PieSlice {
  final String label;
  final int count;
  final double avgScore;

  const PieSlice({required this.label, required this.count, this.avgScore = 0});

  Color get color => _kSubjectColors[label] ?? _kFallbackColors.first;
}

// Doughnut-style pie chart with interactive touch & hold inspection.
class PieChartWidget extends StatefulWidget {
  final List<PieSlice> slices;
  final double size;
  final String? title;

  const PieChartWidget({
    Key? key,
    required this.slices,
    this.size = 180,
    this.title,
  }) : super(key: key);

  @override
  State<PieChartWidget> createState() => _PieChartWidgetState();
}

class _PieChartWidgetState extends State<PieChartWidget> {
  int? _heldSliceIndex;

  void _handleHold(Offset localPosition, List<_ColoredSlice> coloredSlices, int total) {
    if (total == 0 || coloredSlices.isEmpty) return;

    final cx = widget.size / 2;
    final cy = widget.size / 2;
    final dx = localPosition.dx - cx;
    final dy = localPosition.dy - cy;

    final dist = math.sqrt(dx * dx + dy * dy);
    // Ignore touches outside or too deep inside the center hole
    final outerR = math.min(cx, cy);
    if (dist > outerR * 1.25) {
      _clearHold();
      return;
    }

    // Angle starting from top (-pi / 2), normalized to [0, 2*pi)
    double angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    double accumulated = 0;
    int? matchedIndex;
    for (int i = 0; i < coloredSlices.length; i++) {
      final sweep = (coloredSlices[i].slice.count / total) * 2 * math.pi;
      if (angle >= accumulated && angle <= accumulated + sweep) {
        matchedIndex = i;
        break;
      }
      accumulated += sweep;
    }

    if (matchedIndex != null && matchedIndex != _heldSliceIndex) {
      HapticFeedback.selectionClick();
      setState(() {
        _heldSliceIndex = matchedIndex;
      });
    }
  }

  void _clearHold() {
    if (_heldSliceIndex != null) {
      setState(() {
        _heldSliceIndex = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final effectiveTitle = widget.title ?? l10n?.studentDashTestDistribution ?? 'Test Distribution';
    final data = widget.slices.where((s) => s.count > 0).toList();

    if (data.isEmpty) {
      return Column(
        children: [
          if (effectiveTitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                effectiveTitle,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.onSurface,
                  ),
                ),
                textAlign: TextAlign.center,
              ),
            ),
          SizedBox(
            height: 100,
            child: Center(
              child: Text(
                l10n?.studentDashNoTestResultsYet ?? 'No test results yet',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final colored = data.asMap().entries.map((e) {
      final color = _kSubjectColors[e.value.label] ?? _kFallbackColors[e.key % _kFallbackColors.length];
      return _ColoredSlice(e.value, color);
    }).toList();

    final total = data.fold<int>(0, (sum, s) => sum + s.count);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (effectiveTitle.isNotEmpty) ...[
          Text(
            effectiveTitle,
            style: GoogleFonts.inter(
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppConstants.onSurface,
              ),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
        ],
        Center(
          child: GestureDetector(
            onLongPressStart: (d) => _handleHold(d.localPosition, colored, total),
            onLongPressMoveUpdate: (d) => _handleHold(d.localPosition, colored, total),
            onLongPressEnd: (_) => _clearHold(),
            onLongPressCancel: () => _clearHold(),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _PiePainter(
                      slices: colored,
                      heldIndex: _heldSliceIndex,
                    ),
                  ),
                  // Center callout inside doughnut hole
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_heldSliceIndex != null && _heldSliceIndex! < colored.length) ...[
                          Text(
                            colored[_heldSliceIndex!].slice.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: colored[_heldSliceIndex!].color,
                            ),
                          ),
                          Text(
                            '${colored[_heldSliceIndex!].slice.avgScore.toStringAsFixed(0)}%',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppConstants.onSurface,
                            ),
                          ),
                          Text(
                            l10n?.pieChartTestsCount(colored[_heldSliceIndex!].slice.count) ??
                                '${colored[_heldSliceIndex!].slice.count} test${colored[_heldSliceIndex!].slice.count > 1 ? 's' : ''}',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.onSurfaceVariant,
                            ),
                          ),
                        ] else ...[
                          Text(
                            '$total',
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppConstants.onSurface,
                            ),
                          ),
                          Text(
                            l10n?.pieChartTotalTests ?? 'TESTS',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: AppConstants.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Legend table with highlight on active slice
        ...colored.asMap().entries.map((entry) {
          final idx = entry.key;
          final c = entry.value;
          final isHeld = _heldSliceIndex == idx;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(vertical: 3, horizontal: isHeld ? 6 : 0),
            decoration: BoxDecoration(
              color: isHeld ? c.color.withOpacity(0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: c.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.slice.label,
                    style: GoogleFonts.inter(
                      textStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: isHeld ? FontWeight.w800 : FontWeight.w600,
                        color: isHeld ? c.color : AppConstants.onSurface,
                      ),
                    ),
                  ),
                ),
                Text(
                  l10n?.pieChartTestsCount(c.slice.count) ?? '${c.slice.count} tests',
                  style: GoogleFonts.inter(
                    textStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isHeld ? c.color : AppConstants.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '${c.slice.avgScore.toStringAsFixed(0)}%',
                  style: GoogleFonts.inter(
                    textStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isHeld ? c.color : AppConstants.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        Text(
          l10n?.pieChartSummary(total, data.length) ?? 'Total: $total tests across ${data.length} subjects',
          style: GoogleFonts.inter(
            textStyle: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppConstants.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ColoredSlice {
  final PieSlice slice;
  final Color color;
  _ColoredSlice(this.slice, this.color);
}

class _PiePainter extends CustomPainter {
  final List<_ColoredSlice> slices;
  final int? heldIndex;

  _PiePainter({required this.slices, this.heldIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<int>(0, (s, e) => s + e.slice.count);
    if (total == 0) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final baseOuterR = math.min(cx, cy) - 6;
    final baseInnerR = baseOuterR * 0.52;

    double startAngle = -math.pi / 2;
    const gap = 0.028; // radians between slices

    for (int i = 0; i < slices.length; i++) {
      final c = slices[i];
      final sweep = (c.slice.count / total) * 2 * math.pi - gap;
      if (sweep <= 0) continue;

      final isHeld = heldIndex == i;
      final outerR = isHeld ? baseOuterR + 5 : baseOuterR;
      final innerR = isHeld ? baseInnerR - 2 : baseInnerR;

      final paint = Paint()
        ..color = (heldIndex != null && !isHeld) ? c.color.withOpacity(0.45) : c.color
        ..style = PaintingStyle.fill;

      final path = Path();
      final outerRect = Rect.fromCircle(center: Offset(cx, cy), radius: outerR);
      final innerRect = Rect.fromCircle(center: Offset(cx, cy), radius: innerR);

      path.addArc(outerRect, startAngle, sweep);
      path.arcTo(innerRect, startAngle + sweep, -sweep, false);
      path.close();

      canvas.drawPath(path, paint);

      if (isHeld) {
        final strokePaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawPath(path, strokePaint);
      }

      startAngle += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter old) => true;
}
