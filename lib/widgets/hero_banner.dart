import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';

// Plain, cardless page-header treatment used at the top of every dashboard:
// a small eyebrow label, a bold headline, and a rounded icon chip — mirrors
// the flat "Start Your Day & Be Productive" header from the design reference.
class HeroBanner extends StatelessWidget {
  final String eyebrow;
  final String title;
  final IconData icon;
  final Widget? footer;

  const HeroBanner({
    Key? key,
    required this.eyebrow,
    required this.title,
    required this.icon,
    this.footer,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppConstants.primary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppConstants.onSurface,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppConstants.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppConstants.onPrimaryContainer, size: 22),
            ),
          ],
        ),
        if (footer != null) ...[
          const SizedBox(height: AppConstants.spaceMd),
          footer!,
        ],
      ],
    );
  }
}
