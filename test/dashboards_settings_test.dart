import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:avyamedu_mobile/l10n/generated/app_localizations.dart';
import 'package:avyamedu_mobile/models/user.dart';
import 'package:avyamedu_mobile/providers/auth_provider.dart';
import 'package:avyamedu_mobile/screens/admin/admin_dashboard.dart';
import 'package:avyamedu_mobile/screens/shared/settings_screen.dart';
import 'package:avyamedu_mobile/screens/student/student_dashboard.dart';
import 'package:avyamedu_mobile/screens/superadmin/superadmin_dashboard.dart';
import 'package:avyamedu_mobile/screens/teacher/teacher_dashboard.dart';
import 'package:avyamedu_mobile/services/api_service.dart';
import 'package:avyamedu_mobile/services/cache_service.dart';

class FakeApiService extends ApiService {
  @override
  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    if (path.contains('/students/') && path.endsWith('/stats')) {
      return http.Response(
        jsonEncode({
          'attendance_percentage': 90,
          'average_score': 85,
          'total_tests': 2,
          'attendance_points': {'total_attendance_points': 10, 'current_streak': 3},
          'test_points': {'total_test_points': 20, 'test_count': 2, 'breakdown': []},
          'total_points': 30,
          'weekly_attendance': [],
          'performance_trend': [],
        }),
        200,
      );
    }
    if (path == '/students/leaderboard') return http.Response('[]', 200);
    if (path == '/notifications/unread-count') return http.Response(jsonEncode({'count': 0}), 200);
    if (path == '/teachers/stats') {
      return http.Response(
        jsonEncode({
          'total_students': 10,
          'attendance_rate': 88,
          'today_schedule': [],
          'weekly_attendance': [],
          'subject_performance': [],
          'attendance_warnings': [],
        }),
        200,
      );
    }
    if (path == '/teacher-assignments/mine') return http.Response('[]', 200);
    if (path == '/schedules/active-now') return http.Response('null', 200);
    if (path == '/results' || path == '/classes' || path == '/teachers' || path == '/superadmin/payments') {
      return http.Response('[]', 200);
    }
    if (path == '/admin/analytics') {
      return http.Response(
        jsonEncode({
          'total_students': 20,
          'total_teachers': 4,
          'attendance_rate': 91.0,
          'avg_results': 84.0,
          'subject_performance': [],
          'attendance_trend': [],
          'grade_trend': [],
          'section_comparison': [],
          'faculty_spotlight': [],
          'high_performers': [],
          'attendance_warnings': [],
        }),
        200,
      );
    }
    if (path == '/superadmin/analytics') {
      return http.Response(
        jsonEncode({'total_admins': 2, 'total_teachers': 5, 'total_students': 40}),
        200,
      );
    }
    if (path == '/auth/linked-profiles') {
      return http.Response(jsonEncode({'profiles': []}), 200);
    }
    return http.Response('{}', 200);
  }
}

class SpyAuthProvider extends AuthProvider {
  UserProfile? _fakeUser;
  int refreshProfileCalls = 0;

  SpyAuthProvider(super.apiService, this._fakeUser);

  @override
  UserProfile? get user => _fakeUser;

  @override
  bool get isAuthenticated => _fakeUser != null;

  void setFakeUser(UserProfile u) {
    _fakeUser = u;
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {
    refreshProfileCalls += 1;
  }
}

Widget wrapWithApp({
  required ApiService api,
  required AuthProvider auth,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      Provider<ApiService>.value(value: api),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await CacheService.init();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheService.clearAll();
  });

  testWidgets('R2: Pull-to-refresh calls authProvider.refreshProfile() on all 4 dashboards', (WidgetTester tester) async {
    final cases = <({String label, UserProfile user, Widget Function() buildScreen})>[
      (
        label: 'StudentDashboard',
        user: UserProfile(
          id: 'u_stu',
          email: 'stu@test.edu',
          fullName: 'Sam Student',
          firstName: 'Sam',
          role: 'student',
          studentId: 'stu_1',
          grade: '10',
          section: 'A',
          orgId: 'org_1',
          orgName: 'Alpha Academy',
        ),
        buildScreen: () => const StudentDashboard(),
      ),
      (
        label: 'TeacherDashboard',
        user: UserProfile(
          id: 'u_tch',
          email: 'tch@test.edu',
          fullName: 'Tina Teacher',
          firstName: 'Tina',
          role: 'teacher',
          teacherId: 'tch_1',
          assignedClasses: const ['10-A'],
          orgId: 'org_1',
          orgName: 'Alpha Academy',
        ),
        buildScreen: () => const TeacherDashboard(),
      ),
      (
        label: 'AdminDashboard',
        user: UserProfile(
          id: 'u_adm',
          email: 'adm@test.edu',
          fullName: 'Ada Admin',
          firstName: 'Ada',
          role: 'admin',
          orgId: 'org_1',
          orgName: 'Alpha Academy',
        ),
        buildScreen: () => const AdminDashboard(),
      ),
      (
        label: 'SuperAdminDashboard',
        user: UserProfile(
          id: 'u_sup',
          email: 'sup@test.edu',
          fullName: 'Sup Admin',
          firstName: 'Sup',
          role: 'superadmin',
        ),
        buildScreen: () => const SuperAdminDashboard(),
      ),
    ];

    for (final c in cases) {
      final api = FakeApiService();
      final auth = SpyAuthProvider(api, c.user);

      await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: c.buildScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final before = auth.refreshProfileCalls;
      final refreshFinder = find.byType(RefreshIndicator);
      expect(refreshFinder, findsOneWidget, reason: '${c.label} should have RefreshIndicator');
      final refreshWidget = tester.widget<RefreshIndicator>(refreshFinder);
      await refreshWidget.onRefresh();
      await tester.pump();

      expect(
        auth.refreshProfileCalls,
        greaterThan(before),
        reason: '${c.label} RefreshIndicator.onRefresh must call authProvider.refreshProfile()',
      );

      // Unmount cleanly so dashboard periodic timers are disposed
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      auth.dispose();
    }
  });

  testWidgets('R2: SettingsScreen renders single Organization Settings tile and syncs _orgNameController preserving dirty edits', (WidgetTester tester) async {
    final api = FakeApiService();
    final initialUser = UserProfile(
      id: 'u_adm',
      email: 'adm@test.edu',
      fullName: 'Ada Admin',
      firstName: 'Ada',
      lastName: 'Admin',
      role: 'admin',
      orgId: 'org_1',
      orgName: 'Initial Academy',
    );
    final auth = SpyAuthProvider(api, initialUser);

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Duplicate Organization Settings menu tile must be removed
    expect(find.text('Organization Settings'), findsOneWidget);

    // Navigate into Organization Settings view
    await tester.tap(find.text('Organization Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.widgetWithText(TextFormField, 'Initial Academy'), findsOneWidget);

    // When profile refreshes from server and field is clean, _orgNameController syncs automatically
    auth.setFakeUser(UserProfile(
      id: 'u_adm',
      email: 'adm@test.edu',
      fullName: 'Ada Admin',
      firstName: 'Ada',
      lastName: 'Admin',
      role: 'admin',
      orgId: 'org_1',
      orgName: 'Server Updated Academy',
    ));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, 'Server Updated Academy'), findsOneWidget);

    // Once admin edits the field (dirty), subsequent background refreshes must NOT overwrite their unsaved text
    await tester.enterText(find.byType(TextFormField).first, 'Unsaved Admin Draft');
    await tester.pump();

    auth.setFakeUser(UserProfile(
      id: 'u_adm',
      email: 'adm@test.edu',
      fullName: 'Ada Admin',
      firstName: 'Ada',
      lastName: 'Admin',
      role: 'admin',
      orgId: 'org_1',
      orgName: 'Another Background Refresh',
    ));
    await tester.pump();

    expect(find.widgetWithText(TextFormField, 'Unsaved Admin Draft'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });
}
