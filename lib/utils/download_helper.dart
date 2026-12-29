import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

class DownloadHelper {
  static const MethodChannel _channel = MethodChannel('com.avyamlabs.avyamedu/downloader');

  /// Saves a file directly to the user's public Downloads directory on Android (via MediaStore),
  /// with fallbacks to FilePicker.saveFile and system Share sheet.
  static Future<bool> saveFileLocally({
    required BuildContext context,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'application/octet-stream',
    String? successMessage,
  }) async {
    final initialL10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final dialogTitle = initialL10n?.downloadSaveDialogTitle(fileName) ?? 'Save $fileName';
    bool saved = false;
    String? location;

    // 1. Android native MediaStore: saves directly into public Downloads folder
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final result = await _channel.invokeMethod<String>('saveToDownloads', {
          'fileName': fileName,
          'bytes': bytes,
          'mimeType': mimeType,
        });
        if (result != null && result.isNotEmpty) {
          saved = true;
          location = 'Downloads';
        }
      } catch (e) {
        debugPrint('Android native download error: $e');
      }
    }

    // 2. Fallback: Storage Access Framework / system save dialog via FilePicker
    if (!saved && !kIsWeb) {
      try {
        final path = await FilePicker.platform.saveFile(
          dialogTitle: dialogTitle,
          fileName: fileName,
          bytes: bytes,
        );
        if (path != null && path.isNotEmpty) {
          saved = true;
          location = 'chosen folder';
        }
      } catch (e) {
        debugPrint('FilePicker saveFile error: $e');
      }
    }

    // 3. Fallback: Share sheet so user can save to Files / Google Drive / WhatsApp
    if (!saved && !kIsWeb) {
      try {
        await Share.shareXFiles(
          [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
          fileNameOverrides: [fileName],
        );
        return true;
      } catch (e) {
        debugPrint('Share fallback error: $e');
      }
    }

    if (context.mounted) {
      final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
      if (saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage ?? (l10n?.downloadSavedMessage(fileName) ?? 'Downloaded $fileName to $location')),
            backgroundColor: AppConstants.primary,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            action: SnackBarAction(
              label: l10n?.downloadShareAction ?? 'Share',
              textColor: Colors.white,
              onPressed: () {
                Share.shareXFiles(
                  [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
                  fileNameOverrides: [fileName],
                );
              },
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.downloadSaveFailed(fileName) ?? 'Failed to save $fileName'),
            backgroundColor: AppConstants.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }

    return saved;
  }
}
