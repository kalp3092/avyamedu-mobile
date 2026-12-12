import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:io' show Platform;

String _resolveBaseUrl() {
  // Release builds (what `flutter build apk --release` produces, i.e. what
  // gets handed to teammates) always point at the deployed backend — a real
  // device has no way to reach the dev machine's localhost/emulator alias.
  if (kReleaseMode) return 'https://avyamedu-api.avyamlabs.workers.dev/api';
  if (kIsWeb) return 'http://localhost:8787/api';
  if (Platform.isAndroid) return 'http://10.0.2.2:8787/api';
  return 'http://localhost:8787/api';
}

class AppConstants {
  // Bump this string every time you publish a new release to Play Store.
  static const String appVersion = '1.0.16';
  static const int appBuildNumber = 16;

  // Uploads are stored in the D1 database (R2 is not enabled), which caps a
  // single row at about 2 MB. Raise this only after enabling R2 on the backend.
  static const int maxUploadBytes = 2 * 1024 * 1024;

  // Debug builds: web/iOS Simulator/desktop reach the backend via localhost;
  // the Android emulator's virtual NIC maps 10.0.2.2 to the host machine's
  // localhost. Release builds always use the deployed backend (see above).
  static final String baseUrl = _resolveBaseUrl();

  // Core Theme Colors — mint/emerald productivity theme
  static const Color primary = Color(0xFF10B981);
  static const Color primaryContainer = Color(0xFFD1FAE5);
  static const Color onPrimaryContainer = Color(0xFF047857);
  static const Color secondary = Color(0xFF3B82F6);
  static const Color background = Color(0xFFF5F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF16171B);
  static const Color onSurfaceVariant = Color(0xFF8A8D98);
  static const Color outline = Color(0xFFB0B3BC);
  static const Color outlineVariant = Color(0xFFEDEEF1);
  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color onErrorContainer = Color(0xFFB91C1C);
  static const Color surfaceContainerLow = Color(0xFFF7F7F9);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);

  // Near-black used for the raised nav FAB, avatar-group "+N" badges,
  // and other elements that should stay dark regardless of accent color.
  static const Color ink = Color(0xFF16171B);

  // Kept for widgets still built around a start/end gradient pair; both
  // stops are the same solid mint green so those widgets render flat,
  // matching the reference design (no visible gradients).
  static const Color heroGradientStart = Color(0xFF10B981);
  static const Color heroGradientEnd = Color(0xFF10B981);

  // Spacing values
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;

  // Corner radius values
  static const double radiusSm = 16.0;
  static const double radiusMd = 20.0;
  static const double radiusLg = 24.0;
  static const double radiusXl = 28.0;
  static const double radiusFull = 999.0;
}
