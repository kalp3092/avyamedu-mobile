import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../providers/auth_provider.dart';

/// A compact segmented toggle switch for English ('en') and Gujarati ('gu')
/// designed to sit at the right top side of screens (e.g. within AppBar actions
/// or a top-right floating SafeArea).
class LanguageToggle extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const LanguageToggle({
    Key? key,
    this.margin = const EdgeInsets.only(right: 12),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentLang = authProvider.currentLanguage;
    final isGu = currentLang == 'gu';

    return Padding(
      padding: margin,
      child: Center(
        child: Container(
          height: 32,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: AppConstants.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
            border: Border.all(
              color: AppConstants.outlineVariant.withOpacity(0.9),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSegment(
                label: isGu ? 'અં' : 'EN',
                selected: !isGu,
                onTap: () {
                  if (isGu) {
                    HapticFeedback.selectionClick();
                    authProvider.changeLanguage('en');
                  }
                },
              ),
              _buildSegment(
                label: isGu ? 'ગુ' : 'GU',
                selected: isGu,
                onTap: () {
                  if (!isGu) {
                    HapticFeedback.selectionClick();
                    authProvider.changeLanguage('gu');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: selected ? AppConstants.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppConstants.primary.withOpacity(0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.inter(
            textStyle: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? Colors.white : AppConstants.onSurfaceVariant,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}
