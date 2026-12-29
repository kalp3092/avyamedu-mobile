import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../l10n/generated/app_localizations.dart';

// Shown when the backend returns 426 — the installed app version is too old
// and must be updated before it can talk to the new API.
class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key});

  // Replace with your actual Play Store app URL once published.
  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.avyamlabs.avyamedu';

  Future<void> _openPlayStore() async {
    final uri = Uri.parse(_playStoreUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.system_update_rounded, size: 80, color: AppConstants.primary),
              const SizedBox(height: 32),
              Text(
                l10n.forceUpdateTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppConstants.onSurface),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.forceUpdateBody,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurfaceVariant, height: 1.5),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.forceUpdateVersion(AppConstants.appVersion),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _openPlayStore,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l10n.forceUpdateButton),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
