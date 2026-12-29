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
import 'package:avyamedu_mobile/screens/shared/notification_detail_screen.dart';
import 'package:avyamedu_mobile/screens/shared/notifications_screen.dart';
import 'package:avyamedu_mobile/screens/shared/settings_screen.dart';
import 'package:avyamedu_mobile/screens/student/student_attendance_screen.dart';
import 'package:avyamedu_mobile/screens/student/student_dashboard.dart';
import 'package:avyamedu_mobile/screens/superadmin/superadmin_dashboard.dart';
import 'package:avyamedu_mobile/screens/teacher/teacher_dashboard.dart';
import 'package:avyamedu_mobile/services/api_service.dart';
import 'package:avyamedu_mobile/services/cache_service.dart';
import 'package:avyamedu_mobile/utils/leave_l10n.dart';
import 'package:avyamedu_mobile/utils/notification_l10n.dart';
import 'package:avyamedu_mobile/utils/report_utils.dart';
import 'package:avyamedu_mobile/widgets/absence_details_sheet.dart';
import 'package:avyamedu_mobile/widgets/dashboard_drawer.dart';
import 'package:avyamedu_mobile/widgets/donut_chart.dart';
import 'package:avyamedu_mobile/widgets/language_toggle.dart';
import 'package:avyamedu_mobile/widgets/pie_chart_widget.dart';
import 'package:avyamedu_mobile/widgets/privacy_policy_dialog.dart';
import 'package:avyamedu_mobile/widgets/stat_card.dart';

class FakeApiService extends ApiService {
  List<Map<String, dynamic>> todayAbsencesResponse = [];
  List<Map<String, dynamic>> allAbsencesResponse = [];
  List<Map<String, dynamic>> complaintsResponse = [];
  List<Map<String, dynamic>> resultsResponse = [];
  List<Map<String, dynamic>> notificationsResponse = [];
  int absentDistinctDays = 2;
  Map<String, dynamic>? lastCredentialsPayload;

  @override
  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    if (path.contains('/students/') && path.endsWith('/stats')) {
      return http.Response(
        jsonEncode({
          'attendance_percentage': 90,
          'average_score': 85,
          'total_tests': 2,
          'absent_distinct_days': absentDistinctDays,
          'absent_today': todayAbsencesResponse.isNotEmpty,
          'attendance_points': {'total_attendance_points': 10, 'current_streak': 3},
          'test_points': {'total_test_points': 20, 'test_count': 2, 'breakdown': []},
          'total_points': 30,
          'weekly_attendance': [],
          'performance_trend': [],
        }),
        200,
      );
    }
    if (path.startsWith('/attendance/stats/')) {
      return http.Response(
        jsonEncode({
          'percentage': 88.0,
          'total': 20,
          'present': 17,
          'absent': 3,
          'absent_distinct_days': absentDistinctDays,
          'late': 0,
        }),
        200,
      );
    }
    if (path == '/attendance/complaints/my') {
      return http.Response(jsonEncode(complaintsResponse), 200);
    }
    if (path == '/attendance') {
      if (params?['status'] == 'absent') {
        return http.Response(jsonEncode(allAbsencesResponse), 200);
      }
      if (params?['date'] != null) {
        return http.Response(jsonEncode(todayAbsencesResponse), 200);
      }
      return http.Response(jsonEncode(allAbsencesResponse), 200);
    }
    if (path == '/notifications') {
      return http.Response(jsonEncode(notificationsResponse), 200);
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
    if (path == '/results') {
      return http.Response(jsonEncode(resultsResponse), 200);
    }
    if (path == '/classes' || path == '/teachers' || path == '/superadmin/payments') {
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

  @override
  Future<http.Response> put(String path, Map<String, dynamic> body) async {
    if (path == '/auth/me/credentials') {
      lastCredentialsPayload = body;
      return http.Response(
        jsonEncode({
          'detail': 'Credentials updated successfully.',
          'access': 'new_acc',
          'refresh': 'new_ref',
          'user': {
            'id': 'u_stu',
            'first_name': body['first_name'] ?? 'Sam',
            'last_name': body['last_name'] ?? 'Student',
            'full_name': '${body['first_name'] ?? 'Sam'} ${body['last_name'] ?? 'Student'}'.trim(),
            'email': body['email'] ?? 'stu@test.edu',
            'phone': (body['phone']?.toString().isEmpty ?? true) ? null : body['phone'],
            'role': 'student',
            'student_id': 'stu_1',
            'grade': '10',
            'section': 'A',
          },
        }),
        200,
      );
    }
    return http.Response('{}', 200);
  }

  @override
  Future<http.Response> patch(String path, Map<String, dynamic> body) async {
    return http.Response('{}', 200);
  }
}

class SpyAuthProvider extends AuthProvider {
  UserProfile? _fakeUser;
  String _fakeLang;
  int refreshProfileCalls = 0;

  SpyAuthProvider(super.apiService, this._fakeUser, {String lang = 'en'}) : _fakeLang = lang;

  @override
  UserProfile? get user => _fakeUser;

  @override
  String get currentLanguage => _fakeLang;

  @override
  bool get isAuthenticated => _fakeUser != null;

  void setFakeUser(UserProfile u) {
    _fakeUser = u;
    notifyListeners();
  }

  @override
  Future<void> changeLanguage(String language) async {
    _fakeLang = language;
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {
    refreshProfileCalls += 1;
  }

  @override
  Future<String?> updateCredentials({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? newPassword,
  }) async {
    final res = await apiService.put('/auth/me/credentials', {
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (currentPassword != null) 'current_password': currentPassword,
      if (newPassword != null) 'new_password': newPassword,
    });
    if (res.statusCode == 200 && _fakeUser != null) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      _fakeUser = UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
      notifyListeners();
      return null;
    }
    return 'Error';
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
    child: Consumer<AuthProvider>(
      builder: (_, a, __) => MaterialApp(
        locale: Locale(a.currentLanguage),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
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

  testWidgets('R1: SettingsScreen Account Credentials exposes email, optional phone, password fields and requires current password on change', (WidgetTester tester) async {
    final api = FakeApiService();
    final student = UserProfile(
      id: 'u_stu',
      email: 'stu@test.edu',
      phone: null,
      fullName: 'Sam Student',
      firstName: 'Sam',
      lastName: 'Student',
      role: 'student',
      studentId: 'stu_1',
      grade: '10',
      section: 'A',
    );
    final auth = SpyAuthProvider(api, student);

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Account Credentials'));
    await tester.pumpAndSettle();

    // Email and Password fields exist, phone is optional when null
    expect(find.widgetWithText(TextFormField, 'stu@test.edu'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Current Password'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'New Password (optional)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Confirm New Password'), findsOneWidget);

    // Change email without current password -> shows validation error and does not call API
    await tester.enterText(find.widgetWithText(TextFormField, 'stu@test.edu'), 'updated@test.edu');
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pump();

    expect(find.text('Current password is required to change email, phone, or password.'), findsOneWidget);
    expect(api.lastCredentialsPayload, isNull);

    // Enter current password + new password (phone left empty!) -> succeeds
    await tester.enterText(find.widgetWithText(TextFormField, 'Current Password'), 'oldpass123');
    await tester.enterText(find.widgetWithText(TextFormField, 'New Password (optional)'), 'newpass1234');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm New Password'), 'newpass1234');
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();

    expect(api.lastCredentialsPayload?['email'], 'updated@test.edu');
    expect(api.lastCredentialsPayload?['current_password'], 'oldpass123');
    expect(api.lastCredentialsPayload?['new_password'], 'newpass1234');
    expect(auth.user?.email, 'updated@test.edu');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  test('R2: NotificationL10n translates EN <-> GU bidirectionally, keeps custom notes verbatim, and localizes date/time', () {
    final attNotif = {
      'type': 'attendance',
      'title': 'Attendance Updated',
      'message': 'Your attendance for Physics on 2026-12-29 has been marked Absent.',
      'data': {
        'title_en': 'Attendance Updated',
        'message_en': 'Your attendance for Physics on 2026-12-29 has been marked Absent.',
        'title_gu': 'હાજરી અપડેટ થઈ',
        'message_gu': 'તમારી Physics ની 2026-12-29 ના રોજની હાજરી ગેરહાજર તરીકે નોંધાઈ છે.',
      },
    };
    expect(NotificationL10n.resolveTitle(attNotif, 'gu'), 'હાજરી અપડેટ થઈ');
    expect(NotificationL10n.resolveMessage(attNotif, 'gu'), contains('ગેરહાજર'));
    expect(NotificationL10n.resolveTitle(attNotif, 'en'), 'Attendance Updated');
    expect(NotificationL10n.resolveMessage(attNotif, 'en'), contains('Absent'));

    // Legacy fallback with preset complaint + custom note
    final legacyComplaint = {
      'type': 'complaint',
      'title': 'Teacher Remark / Complaint',
      'message': 'A teacher remark was recorded for Maths: Talking during class\nCustom: Needs parent meeting on Friday.',
    };
    final guMsg = NotificationL10n.resolveMessage(legacyComplaint, 'gu');
    expect(guMsg, contains('ચાલુ ક્લાસમાં વાતો કરે છે'));
    expect(guMsg, contains('Needs parent meeting on Friday.'));

    // Localized date/time has no English AM/PM/Jan in Gujarati mode
    final guDate = NotificationL10n.formatDateTime('2026-01-15T04:30:00Z', 'gu');
    expect(guDate, isNot(contains('Jan')));
    expect(guDate, isNot(contains('AM')));
    expect(guDate, isNot(contains('PM')));
    expect(guDate, contains('જાન્યુ'));
  });

  testWidgets('R2: LanguageToggle renders Gujarati segment labels when gu is selected', (WidgetTester tester) async {
    final api = FakeApiService();
    final auth = SpyAuthProvider(api, null, lang: 'en');

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const Scaffold(body: LanguageToggle())));
    await tester.pump();
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('GU'), findsOneWidget);

    await tester.tap(find.text('GU'));
    await tester.pump();
    expect(find.text('અં'), findsOneWidget);
    expect(find.text('ગુ'), findsOneWidget);

    auth.dispose();
  });

  testWidgets('R3 & R4 & R5: StudentDashboard shows red Absent Today alert when absent, omits when present, opens AbsenceDetailsSheet, and displays Teacher Remarks', (WidgetTester tester) async {
    final api = FakeApiService()
      ..absentDistinctDays = 4
      ..todayAbsencesResponse = [
        {
          'id': 'att_1',
          'date': '2026-12-29',
          'created_at': '2026-12-29T09:15:00.000Z',
          'status': 'absent',
          'subject': 'Mathematics',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Prof. Mehta',
        },
      ]
      ..allAbsencesResponse = [
        {
          'id': 'att_1',
          'date': '2026-12-29',
          'created_at': '2026-12-29T09:15:00.000Z',
          'status': 'absent',
          'subject': 'Mathematics',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Prof. Mehta',
        },
      ]
      ..complaintsResponse = [
        {
          'date': '2026-12-28',
          'subject': 'Science',
          'teacher_name': 'Mrs. Patel',
          'complaint_type': 'Homework',
          'complaint_text': 'Homework not completed\nCustom: Please submit lab manual tomorrow.',
        },
      ];

    final student = UserProfile(
      id: 'u_stu',
      email: 'stu@test.edu',
      fullName: 'Sam Student',
      firstName: 'Sam',
      role: 'student',
      studentId: 'stu_1',
      grade: '10',
      section: 'A',
    );
    final auth = SpyAuthProvider(api, student);

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const StudentDashboard()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Flush the 3s one-time popup dialog timer if shown
    await tester.pump(const Duration(seconds: 4));

    // R4: Persistent red Absent Today alert card is rendered
    expect(find.byKey(const Key('absent_today_alert_card')), findsOneWidget);
    expect(find.text('Absent Today'), findsOneWidget);

    // R3: Absent distinct days count is displayed
    expect(find.text('4'), findsOneWidget);

    // R5: Teacher remarks rendered directly on homepage
    expect(find.text('Teacher Remarks'), findsOneWidget);
    expect(find.textContaining('Homework not completed'), findsOneWidget);
    expect(find.textContaining('Please submit lab manual tomorrow.'), findsOneWidget);

    // R3: Tapping Absent Today alert opens AbsenceDetailsSheet with Date/Time, Subject, Class, Assigned Teacher
    await tester.tap(find.byKey(const Key('absent_today_alert_card')));
    await tester.pumpAndSettle();

    expect(find.text('Absence Details'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Class 10-A'), findsOneWidget);
    expect(find.text('Prof. Mehta'), findsOneWidget);

    // Close modal & unmount
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Verify red Absent Today alert is OMITTED when student is NOT absent today
    api.todayAbsencesResponse = [
      {
        'id': 'att_2',
        'date': '2026-12-29',
        'status': 'present',
        'subject': 'Mathematics',
      },
    ];
    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const StudentDashboard()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('absent_today_alert_card')), findsNothing);
    expect(find.text('Absent Today'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('R3: StudentAttendanceScreen displays absent_distinct_days and opens AbsenceDetailsSheet on tap', (WidgetTester tester) async {
    final api = FakeApiService()
      ..absentDistinctDays = 3
      ..allAbsencesResponse = [
        {
          'id': 'att_9',
          'date': '2026-12-20',
          'created_at': '2026-12-20T08:00:00.000Z',
          'status': 'absent',
          'subject': 'Physics',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Dr. Shah',
        },
      ];
    final student = UserProfile(
      id: 'u_stu',
      email: 'stu@test.edu',
      fullName: 'Sam Student',
      firstName: 'Sam',
      role: 'student',
      studentId: 'stu_1',
      grade: '10',
      section: 'A',
    );
    final auth = SpyAuthProvider(api, student);

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const StudentAttendanceScreen()));
    await tester.pumpAndSettle();

    final absentCardFinder = find.textContaining('DAYS ABSENT');
    expect(absentCardFinder, findsOneWidget);
    expect(find.descendant(of: find.byType(StatCard), matching: find.text('3')), findsOneWidget);
    await tester.tap(absentCardFinder);
    await tester.pumpAndSettle();

    expect(find.byType(AbsenceDetailsSheet), findsOneWidget);
    expect(find.text('Absence Details'), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Physics')), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Dr. Shah')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('R6: NotificationsScreen & NotificationDetailScreen render full multi-sentence remarks without truncation', (WidgetTester tester) async {
    const longRemark =
        'Sentence one explains that the student was distracted during the algebra proof. '
        'Sentence two notes that homework from chapter four was not submitted on time. '
        'Sentence three asks parents to review the practice worksheet before Friday.';

    final api = FakeApiService()
      ..notificationsResponse = [
        {
          'id': 'n1',
          'type': 'complaint',
          'title': 'Teacher Remark / Complaint',
          'message': 'A teacher remark was recorded for Mathematics: Custom: $longRemark',
          'is_read': false,
          'created_at': '2026-12-29T09:00:00.000Z',
          'data': {
            'subject': 'Mathematics',
            'complaint_text': 'Custom: $longRemark',
          },
        },
      ];
    final student = UserProfile(
      id: 'u_stu',
      email: 'stu@test.edu',
      fullName: 'Sam Student',
      firstName: 'Sam',
      role: 'student',
      studentId: 'stu_1',
    );
    final auth = SpyAuthProvider(api, student);

    await tester.pumpWidget(wrapWithApp(api: api, auth: auth, child: const NotificationsScreen()));
    await tester.pumpAndSettle();

    // Must render the entire third sentence without ellipsis or maxLines: 2 truncation
    final msgFinder = find.textContaining('review the practice worksheet before Friday.');
    expect(msgFinder, findsOneWidget);
    final textWidget = tester.widget<Text>(msgFinder);
    expect(textWidget.maxLines, isNull);
    expect(textWidget.overflow, isNot(TextOverflow.ellipsis));

    // Tapping opens NotificationDetailScreen with full text too
    await tester.tap(msgFinder);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationDetailScreen), findsOneWidget);
    expect(find.textContaining('review the practice worksheet before Friday.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('R2 Gate 2 repair: Gujarati PrivacyPolicyDialog, DashboardDrawer, leave_l10n, report_utils, and chart defaults have zero hardcoded English', (WidgetTester tester) async {
    final api = FakeApiService();
    final student = UserProfile(
      id: 'u_stu_gu',
      email: 'stu@test.edu',
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      role: 'student',
      studentId: 'stu_1',
      grade: '10',
      section: 'A',
    );
    final auth = SpyAuthProvider(api, student, lang: 'gu');

    // 1. DashboardDrawer shows 'ભાષા' (no '(Language)') + PrivacyPolicyDialog translates all sections
    await tester.pumpWidget(
      wrapWithApp(
        api: api,
        auth: auth,
        child: Scaffold(
          body: Builder(
            builder: (ctx) => SingleChildScrollView(
              child: Column(
                children: [
                  TextButton(
                    onPressed: () => showPrivacyPolicyDialog(ctx),
                    child: const Text('OpenPolicy'),
                  ),
                  const SizedBox(height: 560, child: DashboardDrawer()),
                  const DonutChart(percentage: 80, size: 100),
                  const PieChartWidget(slices: [PieSlice(label: 'Maths', count: 2, avgScore: 85)], size: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ભાષા'), findsOneWidget);
    expect(find.textContaining('(Language)'), findsNothing);
    expect(find.text('હાજરી'), findsOneWidget);
    expect(find.text('કસોટી વિતરણ'), findsOneWidget);

    await tester.tap(find.text('OpenPolicy'));
    await tester.pumpAndSettle();

    expect(find.textContaining('છેલ્લું અપડેટ: 04-ઓક્ટો-2026'), findsOneWidget);
    expect(find.text('1. તમારા ડેટા માટે કોણ જવાબદાર છે'), findsOneWidget);
    expect(find.text('12. અમારો સંપર્ક કરો'), findsOneWidget);
    expect(find.textContaining('1. Who is responsible'), findsNothing);
    expect(find.text('બંધ કરો'), findsOneWidget);

    // 2. leave_l10n & report_utils Gujarati outputs
    final ctx = tester.element(find.text('OpenPolicy'));
    final l10nGu = AppLocalizations.of(ctx);
    expect(localizeLeaveStatus(l10nGu, 'pending'), 'બાકી');
    expect(localizeLeaveStatus(l10nGu, 'approved'), 'મંજૂર');
    expect(localizeLeaveStatus(l10nGu, 'rejected'), 'નામંજૂર');
    expect(localizeLeaveType(l10nGu, 'Full Day'), 'સંપૂર્ણ દિવસ');
    expect(localizeLeaveType(l10nGu, 'Single Day'), 'એક દિવસ');
    expect(localizeLeaveType(l10nGu, 'Medical'), 'તબીબી');

    final cells = buildCalendarCells({}, DateTime(2026, 1, 1), DateTime(2026, 1, 2), langCode: 'gu');
    expect(cells.any((c) => c.monthLabel == 'જાન્યુ'), isTrue);

    final reportStats = computeReportStats([], DateTime(2026, 1, 1), DateTime(2026, 1, 2));
    final csv = buildIndividualReportCsv(
      name: 'Aarav',
      phone: '9999999999',
      stats: reportStats,
      start: DateTime(2026, 1, 1),
      end: DateTime(2026, 1, 2),
      breakdown: const [],
      langCode: 'gu',
    );
    expect(csv, contains('વ્યક્તિગત હાજરી અહેવાલ'));
    expect(csv, contains('દૈનિક હાજરી રેકોર્ડ'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });
}
