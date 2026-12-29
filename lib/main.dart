import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'constants.dart';
import 'l10n/generated/app_localizations.dart';
import 'services/api_service.dart';
import 'services/push_notification_service.dart';
import 'services/app_update_service.dart';
import 'services/cache_service.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/apply_screen.dart';
import 'screens/student/student_dashboard.dart';
import 'screens/student/student_attendance_screen.dart';
import 'screens/student/student_results_screen.dart';
import 'screens/student/student_achievements_screen.dart';
import 'screens/student/student_homework_screen.dart';
import 'screens/student/student_schedule_screen.dart';
import 'screens/teacher/teacher_dashboard.dart';
import 'screens/teacher/attendance_screen.dart';
import 'screens/teacher/leave_request_screen.dart';
import 'screens/teacher/teacher_homework_screen.dart';
import 'screens/teacher/teacher_record_marks_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/admin/leave_approval_screen.dart';
import 'screens/superadmin/superadmin_dashboard.dart';
import 'screens/superadmin/payments_screen.dart';
import 'screens/shared/profile_screen.dart';
import 'screens/shared/notifications_screen.dart';
import 'screens/shared/notification_detail_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/chat/chat_conversation_screen.dart';
import 'screens/shared/force_update_screen.dart';
import 'widgets/launch_logo_overlay.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // GoogleFonts.inter() is called on nearly every screen. Without this, each
  // of those calls can trigger a network fetch + font-matching pass on the
  // main isolate the first time it runs — that's what was blocking the UI
  // thread and dropping frames right at login. Disabling runtime fetching
  // makes it fall back to the platform's bundled default font instantly
  // instead of waiting on a font download.
  GoogleFonts.config.allowRuntimeFetching = false;

  final apiService = ApiService();
  final authProvider = AuthProvider(apiService, pushService: PushNotificationService.instance);

  // Concurrently warm up offline cache, session, and push notifications
  // to avoid serial native channel bottlenecks before first frame render.
  await Future.wait([
    CacheService.init(),
    authProvider.loadSession(),
    PushNotificationService.instance.init(),
  ]);

  if (authProvider.isAuthenticated) {
    // Fire-and-forget: don't block startup on a network round trip.
    PushNotificationService.instance.registerToken(apiService);
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ],
      child: ValueListenableBuilder<bool>(
        valueListenable: apiService.forceUpdateRequired,
        builder: (context, needsUpdate, _) {
          if (needsUpdate) {
            final lang = Provider.of<AuthProvider>(context).currentLanguage;
            return MaterialApp(
              home: const ForceUpdateScreen(),
              debugShowCheckedModeBanner: false,
              locale: Locale(lang),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('en'),
                Locale('gu'),
              ],
            );
          }
          return const AvyamEduApp();
        },
      ),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    PushNotificationService.instance.consumePendingTap();
    await PushNotificationService.instance.requestPermission();
    if (authProvider.isAuthenticated) {
      PushNotificationService.instance.startInAppSync(apiService);
    }
    void triggerUpdateCheck() {
      final navContext = PushNotificationService.instance.navigatorKey.currentContext;
      if (navContext != null) {
        AppUpdateService.instance.checkForUpdate(navContext, apiService: apiService);
      }
    }
    triggerUpdateCheck();
    Future.delayed(const Duration(milliseconds: 800), triggerUpdateCheck);
  });
}

// Default MaterialScrollBehavior only allows touch/stylus drag-to-scroll;
// on web/desktop builds (tested via mouse, e.g. `flutter run -d chrome`)
// that leaves every scroll view unscrollable by click-and-drag.
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

class AvyamEduApp extends StatelessWidget {
  const AvyamEduApp({Key? key}) : super(key: key);

  String _homeRouteFor(String? role) {
    switch (role) {
      case 'student':
        return '/student/dashboard';
      case 'teacher':
        return '/teacher/dashboard';
      case 'admin':
        return '/admin/dashboard';
      case 'superadmin':
        return '/superadmin/dashboard';
      default:
        return '/login';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    final locale = Locale(authProvider.currentLanguage);

    return MaterialApp(
      title: authProvider.user?.orgName ?? 'Avyam Edu',
      debugShowCheckedModeBanner: false,
      navigatorKey: PushNotificationService.instance.navigatorKey,
      scrollBehavior: AppScrollBehavior(),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('gu'),
      ],
      theme: ThemeData(
        useMaterial3: true,
        // References the locally-bundled font declared in pubspec.yaml (family
        // "Inter") directly, rather than routing through GoogleFonts.inter()
        // here — same font, no risk of a network round-trip on first paint.
        fontFamily: 'Inter',
        colorScheme: const ColorScheme.light(
          primary: AppConstants.primary,
          onPrimary: Colors.white,
          primaryContainer: AppConstants.primaryContainer,
          onPrimaryContainer: AppConstants.onPrimaryContainer,
          secondary: AppConstants.secondary,
          onSecondary: Colors.white,
          surface: AppConstants.surface,
          onSurface: AppConstants.onSurface,
          onSurfaceVariant: AppConstants.onSurfaceVariant,
          outline: AppConstants.outline,
          outlineVariant: AppConstants.outlineVariant,
          error: AppConstants.error,
          onError: Colors.white,
          errorContainer: AppConstants.errorContainer,
          onErrorContainer: AppConstants.onErrorContainer,
          surfaceContainerLow: AppConstants.surfaceContainerLow,
          surfaceContainerLowest: AppConstants.surfaceContainerLowest,
        ),
        scaffoldBackgroundColor: AppConstants.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.background,
          foregroundColor: AppConstants.onSurface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: AppConstants.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
          margin: EdgeInsets.zero,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusFull)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppConstants.primary,
            side: const BorderSide(color: AppConstants.primary, width: 1.4),
            padding: const EdgeInsets.symmetric(vertical: 14.0),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusFull)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppConstants.surfaceContainerLow,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            borderSide: const BorderSide(color: AppConstants.primary, width: 1.5),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppConstants.primary),
      ),
      // App Routing Table
      builder: (context, child) => LaunchLogoOverlay(
        user: authProvider.user,
        child: child ?? const SizedBox.shrink(),
      ),
      initialRoute: authProvider.isAuthenticated ? _homeRouteFor(authProvider.user?.role) : '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/apply': (context) => const ApplyScreen(),

        '/student/dashboard': (context) => const StudentDashboard(),
        '/student/attendance': (context) => const StudentAttendanceScreen(),
        '/student/results': (context) => const StudentResultsScreen(),
        '/student/achievements': (context) => const StudentAchievementsScreen(),
        '/student/homework': (context) => const StudentHomeworkScreen(),
        '/student/schedule': (context) => const StudentScheduleScreen(),

        '/teacher/dashboard': (context) => const TeacherDashboard(),
        '/teacher/attendance': (context) => const AttendanceScreen(),
        '/teacher/leave': (context) => const LeaveRequestScreen(),
        '/teacher/homework': (context) => const TeacherHomeworkScreen(),
        '/teacher/record-marks': (context) => const TeacherRecordMarksScreen(),

        '/admin/dashboard': (context) => const AdminDashboard(),
        '/admin/leave': (context) => const LeaveApprovalScreen(),

        '/superadmin/dashboard': (context) => const SuperAdminDashboard(),
        '/superadmin/payments': (context) => const PaymentsScreen(),

        // Generic routes usable by any authenticated role
        '/profile': (context) => const ProfileScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/notifications/detail': (context) => const NotificationDetailScreen(),
        '/chat/list': (context) => const ChatListScreen(),
        '/chat/conversation': (context) => const ChatConversationScreen(),
      },
    );
  }
}
