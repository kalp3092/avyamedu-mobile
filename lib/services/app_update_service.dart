import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';
import 'api_service.dart';

class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.avyamlabs.avyamedu';
  static const String _marketUrl =
      'market://details?id=com.avyamlabs.avyamedu';

  bool _isChecking = false;

  /// Checks if a new update is available on Play Store or via Backend.
  /// If available, shows the update popup with "Update" and "Later".
  /// Tapping "Later" dismisses it for now; every time the user opens the app,
  /// they will see the update popup until they install the update.
  Future<void> checkForUpdate(BuildContext context, {ApiService? apiService}) async {
    if (_isChecking) return;
    if (!Platform.isAndroid) return;
    _isChecking = true;

    try {
      // 1. Check Google Play Store native in-app updates
      AppUpdateInfo? updateInfo;
      bool playStoreChecked = false;
      try {
        updateInfo = await InAppUpdate.checkForUpdate();
        playStoreChecked = true;
      } catch (e) {
        // Fails when running from direct APK / debug build (not installed via Play Store)
        print('InAppUpdate check info: $e');
      }

      if (updateInfo != null && updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        if (!context.mounted) return;
        _showUpdateDialog(
          context,
          onUpdate: () async {
            try {
              if (updateInfo!.immediateUpdateAllowed) {
                await InAppUpdate.performImmediateUpdate();
              } else if (updateInfo.flexibleUpdateAllowed) {
                await InAppUpdate.startFlexibleUpdate();
              } else {
                await openPlayStore();
              }
            } catch (_) {
              await openPlayStore();
            }
          },
        );
        return;
      }

      // If Play Store responded cleanly with no update available (e.g. a new release
      // is still under review), do NOT fall back to /app/version.
      if (playStoreChecked) return;

      // 2. Check Backend version endpoint as fallback
      if (apiService != null) {
        try {
          final res = await apiService.get('/app/version');
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            final latestCode = (data['latest_version_code'] as num?)?.toInt() ?? 0;
            const currentCode = AppConstants.appBuildNumber;

            if (latestCode > currentCode) {
              if (!context.mounted) return;
              _showUpdateDialog(
                context,
                latestVersion: data['latest_version']?.toString(),
                onUpdate: openPlayStore,
              );
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      print('App update check error: $e');
    } finally {
      _isChecking = false;
    }
  }

  static Future<void> openPlayStore() async {
    try {
      final marketUri = Uri.parse(_marketUrl);
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      final webUri = Uri.parse(_playStoreUrl);
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  void _showUpdateDialog(
    BuildContext context, {
    String? latestVersion,
    required Future<void> Function() onUpdate,
  }) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final versionSuffix = latestVersion != null ? ' (v$latestVersion)' : '';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppConstants.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.system_update_rounded, color: AppConstants.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n?.appUpdateAvailableTitle ?? 'Update Available',
                style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 17, color: AppConstants.onSurface),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.appUpdateBody(versionSuffix) ??
                  'A new update of Avyam Edu is available on the Google Play Store.$versionSuffix',
              style: GoogleFonts.inter(fontSize: 13.5, height: 1.45, color: AppConstants.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              l10n?.appUpdateSubtitle ??
                  'Please update to get the latest features, performance improvements, and bug fixes.',
              style: GoogleFonts.inter(fontSize: 12, color: AppConstants.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n?.appUpdateLater ?? 'Later',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await onUpdate();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              l10n?.appUpdateNow ?? 'Update',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
