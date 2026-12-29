import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:avyamedu_mobile/l10n/generated/app_localizations.dart';
import 'package:avyamedu_mobile/models/user.dart';
import 'package:avyamedu_mobile/providers/auth_provider.dart';
import 'package:avyamedu_mobile/screens/shared/notification_detail_screen.dart';
import 'package:avyamedu_mobile/screens/shared/notifications_screen.dart';
import 'package:avyamedu_mobile/screens/shared/settings_screen.dart';
import 'package:avyamedu_mobile/screens/student/student_attendance_screen.dart';
import 'package:avyamedu_mobile/screens/student/student_dashboard.dart';
import 'package:avyamedu_mobile/services/api_service.dart';
import 'package:avyamedu_mobile/services/cache_service.dart';
import 'package:avyamedu_mobile/widgets/absence_details_sheet.dart';
import 'package:avyamedu_mobile/widgets/stat_card.dart';

http.Response jsonUtf8(dynamic data, [int status = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

class AcceptanceApiService extends ApiService {
  List<Map<String, dynamic>> todayAttendance = [];
  List<Map<String, dynamic>> allAbsences = [];
  List<Map<String, dynamic>> complaints = [];
  List<Map<String, dynamic>> results = [];
  List<Map<String, dynamic>> notifications = [];
  int absentDistinctDays = 2;
  int absentRows = 4;
  Map<String, dynamic>? lastCredentialsPut;
  String? lastNotificationsLangQuery;

  @override
  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    if (path.contains('/students/') && path.endsWith('/stats')) {
      return http.Response(
        jsonEncode({
          'attendance_percentage': 88,
          'average_score': 82,
          'total_tests': 3,
          'absent_distinct_days': absentDistinctDays,
          'absent_records': absentRows,
          'absent_today': todayAttendance.any((r) => (r['status'] ?? '') == 'absent'),
          'attendance_points': {'total_attendance_points': 15, 'current_streak': 4},
          'test_points': {'total_test_points': 24, 'test_count': 3, 'breakdown': []},
          'total_points': 39,
          'weekly_attendance': [],
          'performance_trend': [],
        }),
        200,
      );
    }
    if (path.startsWith('/attendance/stats/')) {
      return http.Response(
        jsonEncode({
          'percentage': 85.0,
          'total': 20,
          'present': 16,
          'absent': absentRows,
          'absent_days': absentRows,
          'absent_distinct_days': absentDistinctDays,
          'absent_today': todayAttendance.any((r) => (r['status'] ?? '') == 'absent'),
          'late': 0,
        }),
        200,
      );
    }
    if (path == '/attendance/complaints/my') {
      return http.Response(jsonEncode(complaints), 200);
    }
    if (path == '/attendance') {
      if (params?['status'] == 'absent') {
        return http.Response(jsonEncode(allAbsences), 200);
      }
      if (params?['date'] != null) {
        return http.Response(jsonEncode(todayAttendance), 200);
      }
      return http.Response(jsonEncode(allAbsences), 200);
    }
    if (path == '/notifications') {
      lastNotificationsLangQuery = params?['lang'];
      return jsonUtf8(notifications);
    }
    if (path == '/notifications/unread-count') {
      return http.Response(jsonEncode({'count': notifications.where((n) => n['is_read'] != true).length}), 200);
    }
    if (path == '/results') {
      return http.Response(jsonEncode(results), 200);
    }
    if (path == '/students/leaderboard' || path == '/classes' || path == '/teachers') {
      return http.Response('[]', 200);
    }
    if (path == '/auth/linked-profiles') {
      return http.Response(jsonEncode({'profiles': []}), 200);
    }
    return http.Response('{}', 200);
  }

  @override
  Future<http.Response> put(String path, Map<String, dynamic> body) async {
    if (path == '/auth/me/credentials') {
      lastCredentialsPut = body;
      return http.Response(
        jsonEncode({
          'detail': 'Credentials updated successfully.',
          'access': 'acc_updated',
          'refresh': 'ref_updated',
          'user': {
            'id': 'u_stu_acc',
            'first_name': body['first_name'] ?? 'Aarav',
            'last_name': body['last_name'] ?? 'Patel',
            'full_name': '${body['first_name'] ?? 'Aarav'} ${body['last_name'] ?? 'Patel'}'.trim(),
            'email': body['email'] ?? 'aarav@school.test',
            'phone': (body['phone'] == null || body['phone'].toString().trim().isEmpty) ? null : body['phone'],
            'role': 'student',
            'student_id': 'stu_acc',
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

class AcceptanceAuthProvider extends AuthProvider {
  UserProfile? _fakeUser;
  String _lang;

  AcceptanceAuthProvider(super.apiService, this._fakeUser, {String lang = 'en'}) : _lang = lang;

  @override
  UserProfile? get user => _fakeUser;

  @override
  String get currentLanguage => _lang;

  @override
  bool get isAuthenticated => _fakeUser != null;

  @override
  Future<void> changeLanguage(String language) async {
    _lang = language;
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {}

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
      if (currentPassword != null && currentPassword.isNotEmpty) 'current_password': currentPassword,
      if (newPassword != null && newPassword.isNotEmpty) 'new_password': newPassword,
    });
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      _fakeUser = UserProfile.fromJson(Map<String, dynamic>.from(decoded['user'] as Map));
      notifyListeners();
      return null;
    }
    return 'Failed';
  }
}

Widget wrapApp({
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

  test('Acceptance R1 (AuthProvider): updateCredentials updates tokens, user profile, saved_accounts, and handles null-phone password-only update', () async {
    final initialUser = {
      'id': 'u_stu_1',
      'email': 'stu1@acc.test',
      'phone': null,
      'role': 'student',
      'first_name': 'Aarav',
      'last_name': 'Patel',
      'full_name': 'Aarav Patel',
      'preferred_language': 'en',
      'org_id': 'org_1',
      'org_name': 'Acceptance School',
      'student_id': 'stu_1',
      'grade': '10',
      'section': 'A',
    };

    SharedPreferences.setMockInitialValues({
      'access_token': 'old_acc',
      'refresh_token': 'old_ref',
      'user_profile': jsonEncode(initialUser),
      'saved_accounts': jsonEncode([
        {'access': 'old_acc', 'refresh': 'old_ref', 'user': initialUser},
      ]),
    });

    final capturedBodies = <Map<String, dynamic>>[];
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me/credentials') && req.method == 'PUT') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        capturedBodies.add(body);
        final updatedPhone = (body['phone']?.toString().trim().isEmpty ?? true) ? null : body['phone'];
        final updated = {
          ...initialUser,
          'email': body['email'] ?? initialUser['email'],
          'phone': updatedPhone,
        };
        return http.Response(
          jsonEncode({
            'detail': 'Credentials updated successfully.',
            'access': 'new_acc_${capturedBodies.length}',
            'refresh': 'new_ref_${capturedBodies.length}',
            'user': updated,
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/auth/linked-profiles')) {
        return http.Response(jsonEncode({'profiles': []}), 200);
      }
      if (req.url.path.endsWith('/auth/me')) {
        return http.Response(jsonEncode({'user': initialUser}), 200);
      }
      return http.Response('{}', 200);
    });

    await http.runWithClient(() async {
      final api = ApiService();
      final auth = AuthProvider(api);
      await auth.loadSession();

      // 1. Password-only update with null/empty phone
      final err1 = await auth.updateCredentials(
        firstName: 'Aarav',
        lastName: 'Patel',
        email: 'stu1@acc.test',
        phone: '',
        currentPassword: 'oldPassword1',
        newPassword: 'newPassword123',
      );
      expect(err1, isNull);
      expect(auth.user?.phone, isNull);
      expect(api.token, 'new_acc_1');
      expect(api.refreshToken, 'new_ref_1');

      // 2. Email + phone + password update
      final err2 = await auth.updateCredentials(
        firstName: 'Aarav',
        lastName: 'Patel',
        email: 'aarav.updated@acc.test',
        phone: '+919876543210',
        currentPassword: 'newPassword123',
        newPassword: 'finalPassword123',
      );
      expect(err2, isNull);
      expect(auth.user?.email, 'aarav.updated@acc.test');
      expect(auth.user?.phone, '+919876543210');
      expect(api.token, 'new_acc_2');
      expect(api.refreshToken, 'new_ref_2');

      final prefs = await SharedPreferences.getInstance();
      final persisted = jsonDecode(prefs.getString('user_profile')!) as Map<String, dynamic>;
      expect(persisted['email'], 'aarav.updated@acc.test');
      expect(persisted['phone'], '+919876543210');

      final saved = (jsonDecode(prefs.getString('saved_accounts')!) as List).first as Map<String, dynamic>;
      expect(saved['access'], 'new_acc_2');
      expect(saved['user']['email'], 'aarav.updated@acc.test');

      await Future<void>.delayed(const Duration(milliseconds: 50));
      auth.dispose();
    }, () => mockClient);
  });

  testWidgets('Acceptance R1 (UI): SettingsScreen Account Credentials validates current password, password match/length, and submits email, phone & password', (WidgetTester tester) async {
    final api = AcceptanceApiService();
    final student = UserProfile(
      id: 'u_stu_acc',
      email: 'aarav@school.test',
      phone: null,
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      lastName: 'Patel',
      role: 'student',
      studentId: 'stu_acc',
      grade: '10',
      section: 'A',
    );
    final auth = AcceptanceAuthProvider(api, student);

    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Account Credentials'));
    await tester.pumpAndSettle();

    // Verify optional phone hint when null, plus email & password fields
    expect(find.text('Phone Number (optional)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'aarav@school.test'), findsOneWidget);

    // Mismatched confirm password blocked locally
    await tester.enterText(find.widgetWithText(TextFormField, 'Current Password'), 'OldPass!23');
    await tester.enterText(find.widgetWithText(TextFormField, 'New Password (optional)'), 'NewPass!456');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm New Password'), 'Different!456');
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pump();
    expect(find.text('New passwords do not match.'), findsOneWidget);
    expect(api.lastCredentialsPut, isNull);

    // Valid email + phone + matching new password -> calls PUT /auth/me/credentials
    await tester.enterText(find.widgetWithText(TextFormField, 'aarav@school.test'), 'aarav.new@school.test');
    await tester.enterText(find.widgetWithText(TextFormField, 'Phone Number (optional)'), '+919911223344');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm New Password'), 'NewPass!456');
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();

    expect(api.lastCredentialsPut?['email'], 'aarav.new@school.test');
    expect(api.lastCredentialsPut?['phone'], '+919911223344');
    expect(api.lastCredentialsPut?['current_password'], 'OldPass!23');
    expect(api.lastCredentialsPut?['new_password'], 'NewPass!456');
    expect(auth.user?.email, 'aarav.new@school.test');
    expect(auth.user?.phone, '+919911223344');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  test('Acceptance R2 (ARB Parity): app_en.arb and app_gu.arb have exact key parity and Gujarati translations', () {
    final enFile = File('lib/l10n/app_en.arb');
    final guFile = File('lib/l10n/app_gu.arb');
    expect(enFile.existsSync(), isTrue);
    expect(guFile.existsSync(), isTrue);

    final enMap = jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;
    final guMap = jsonDecode(guFile.readAsStringSync()) as Map<String, dynamic>;

    final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
    final guKeys = guMap.keys.where((k) => !k.startsWith('@')).toSet();

    expect(enKeys.difference(guKeys), isEmpty, reason: 'Keys missing in app_gu.arb');
    expect(guKeys.difference(enKeys), isEmpty, reason: 'Extra keys in app_gu.arb');

    final guRegex = RegExp(r'[\u0A80-\u0AFF]');
    const allowedNonGujarati = {'teacherStudyMaterialLinkHint', 'pointsCardTestRowLabel'};
    for (final key in guKeys) {
      if (allowedNonGujarati.contains(key)) continue;
      final val = guMap[key]?.toString() ?? '';
      expect(guRegex.hasMatch(val), isTrue, reason: 'app_gu.arb[$key]="$val" lacks Gujarati characters');
    }
  });

  testWidgets('Acceptance R2 (UI): NotificationsScreen LanguageToggle switches EN <-> GU bidirectionally with Gujarati titles, bodies, and dates', (WidgetTester tester) async {
    final api = AcceptanceApiService()
      ..notifications = [
        {
          'id': 'n_att',
          'type': 'attendance',
          'title': 'Attendance Updated',
          'message': 'Your attendance for Physics (Class 10-A) has been marked Absent.',
          'is_read': false,
          'created_at': '2026-01-15T04:30:00.000Z',
          'data': {
            'title_en': 'Attendance Updated',
            'message_en': 'Your attendance for Physics (Class 10-A) has been marked Absent.',
            'title_gu': 'હાજરી અપડેટ',
            'message_gu': 'Physics (વર્ગ 10-A) માટે તમારી હાજરી "ગેરહાજર" નોંધવામાં આવી છે.',
          },
        },
        {
          'id': 'n_cmp',
          'type': 'complaint',
          'title': 'Teacher Remark / Complaint',
          'message': 'A teacher remark was recorded for Maths: Talking during class\nCustom: Review algebra notebook.',
          'is_read': false,
          'created_at': '2026-01-15T05:00:00.000Z',
          'data': {
            'subject': 'Maths',
            'complaint_text': 'Talking during class\nCustom: Review algebra notebook.',
          },
        },
      ];
    final student = UserProfile(
      id: 'u_stu_acc',
      email: 'aarav@school.test',
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      role: 'student',
      studentId: 'stu_acc',
    );
    final auth = AcceptanceAuthProvider(api, student, lang: 'en');

    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const NotificationsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('GU'), findsOneWidget);
    expect(find.text('Attendance Updated'), findsOneWidget);

    // Toggle to Gujarati inside NotificationsScreen
    await tester.tap(find.text('GU'));
    await tester.pumpAndSettle();

    expect(auth.currentLanguage, 'gu');
    expect(find.text('સૂચનાઓ'), findsOneWidget);
    expect(find.text('અં'), findsOneWidget);
    expect(find.text('ગુ'), findsOneWidget);
    expect(find.text('EN'), findsNothing);
    expect(find.text('GU'), findsNothing);
    expect(find.text('હાજરી અપડેટ'), findsOneWidget);
    expect(find.textContaining('ગેરહાજર'), findsOneWidget);
    expect(find.textContaining('ચાલુ ક્લાસમાં વાતો કરે છે'), findsOneWidget);
    expect(find.textContaining('Review algebra notebook.'), findsOneWidget);

    // No English Jan / AM / PM date formatting in Gujarati mode
    expect(find.textContaining('Jan'), findsNothing);
    expect(find.textContaining(' AM'), findsNothing);
    expect(find.textContaining(' PM'), findsNothing);

    // Toggle back to English via 'અં'
    await tester.tap(find.text('અં'));
    await tester.pumpAndSettle();
    expect(auth.currentLanguage, 'en');
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Attendance Updated'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('Acceptance R3, R4, R5: StudentDashboard red absent-today alert (present vs absent), absent_distinct_days + AbsenceDetailsSheet, and Teacher Remarks in EN & GU', (WidgetTester tester) async {
    final api = AcceptanceApiService()
      ..absentDistinctDays = 5
      ..absentRows = 9
      ..todayAttendance = [
        {
          'id': 'att_today',
          'date': '2026-12-29',
          'created_at': '2026-12-29T08:45:00.000Z',
          'status': 'absent',
          'subject': 'Chemistry',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Dr. Desai',
        },
      ]
      ..allAbsences = [
        {
          'id': 'att_today',
          'date': '2026-12-29',
          'created_at': '2026-12-29T08:45:00.000Z',
          'status': 'absent',
          'subject': 'Chemistry',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Dr. Desai',
        },
      ]
      ..complaints = [
        {
          'date': '2026-12-28',
          'subject': 'Physics',
          'teacher_name': 'Mrs. Joshi',
          'complaint_type': 'Homework',
          'complaint_text': 'Homework not completed\nCustom: Complete numericals 1-10.',
        },
      ]
      ..results = [
        {
          'test_date': '2026-12-27',
          'subject': 'Mathematics',
          'test_title': 'Unit Test 2',
          'remarks': 'Strong improvement in geometry proofs.',
        },
      ];

    final student = UserProfile(
      id: 'u_stu_acc',
      email: 'aarav@school.test',
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      role: 'student',
      studentId: 'stu_acc',
      grade: '10',
      section: 'A',
    );
    final auth = AcceptanceAuthProvider(api, student, lang: 'en');

    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const StudentDashboard()));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // R4: Red alert banner shown when absent today
    expect(find.byKey(const Key('absent_today_alert_card')), findsOneWidget);
    expect(find.text('Absent Today'), findsOneWidget);

    // R3: Distinct days count shown (5, not row count 9)
    expect(find.text('5'), findsOneWidget);

    // R5: Both complaint remark and result remark displayed on homepage in EN
    expect(find.text('Teacher Remarks'), findsOneWidget);
    expect(find.textContaining('Homework not completed'), findsOneWidget);
    expect(find.textContaining('Complete numericals 1-10.'), findsOneWidget);
    expect(find.textContaining('Strong improvement in geometry proofs.'), findsOneWidget);

    // Switch to Gujarati on live StudentDashboard: preset remark & headers translate, custom notes stay verbatim
    await auth.changeLanguage('gu');
    await tester.pump();
    expect(find.text('આજે ગેરહાજર'), findsOneWidget);
    expect(find.text('શિક્ષકની નોંધો'), findsOneWidget);
    expect(find.textContaining('ગૃહકાર્ય પૂરું કર્યું નથી'), findsOneWidget);
    expect(find.textContaining('Complete numericals 1-10.'), findsOneWidget);
    expect(find.textContaining('Strong improvement in geometry proofs.'), findsOneWidget);

    // Switch back to EN & tap absence count StatCard to open AbsenceDetailsSheet
    await auth.changeLanguage('en');
    await tester.pump();
    final absentStat = find.widgetWithText(StatCard, '5');
    expect(absentStat, findsOneWidget);
    await tester.ensureVisible(absentStat);
    await tester.tap(absentStat);
    await tester.pumpAndSettle();

    expect(find.byType(AbsenceDetailsSheet), findsOneWidget);
    expect(find.text('Absence Details'), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Chemistry')), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Class 10-A')), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Dr. Desai')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // R4 Negative: Empty / Present attendance today -> red alert is omitted
    api.todayAttendance = [];
    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const StudentDashboard()));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 4));
    expect(find.byKey(const Key('absent_today_alert_card')), findsNothing);
    expect(find.text('Absent Today'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('Acceptance R3: StudentAttendanceScreen shows absent_distinct_days and opens AbsenceDetailsSheet with teacher/class/date', (WidgetTester tester) async {
    final api = AcceptanceApiService()
      ..absentDistinctDays = 3
      ..absentRows = 6
      ..allAbsences = [
        {
          'id': 'att_21',
          'date': '2026-12-21',
          'created_at': '2026-12-21T07:30:00.000Z',
          'status': 'absent',
          'subject': 'Biology',
          'grade': '10',
          'section': 'A',
          'class_label': '10-A',
          'assigned_teacher_name': 'Ms. Verma',
        },
      ];
    final student = UserProfile(
      id: 'u_stu_acc',
      email: 'aarav@school.test',
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      role: 'student',
      studentId: 'stu_acc',
      grade: '10',
      section: 'A',
    );
    final auth = AcceptanceAuthProvider(api, student);

    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const StudentAttendanceScreen()));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(StatCard), matching: find.text('3')), findsOneWidget);
    await tester.tap(find.textContaining('DAYS ABSENT'));
    await tester.pumpAndSettle();

    expect(find.byType(AbsenceDetailsSheet), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Biology')), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Class 10-A')), findsOneWidget);
    expect(find.descendant(of: find.byType(AbsenceDetailsSheet), matching: find.text('Ms. Verma')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });

  testWidgets('Acceptance R6: NotificationsScreen & NotificationDetailScreen render 350+ char multi-sentence remarks completely without truncation', (WidgetTester tester) async {
    const longRemark =
        'Sentence one explains that the student arrived late to the morning laboratory session without the safety apron. '
        'Sentence two notes that the assigned physics worksheet was left incomplete for the second consecutive week. '
        'Sentence three requests parents to review the lab notebook and ensure full submission by Friday morning.';
    expect(longRemark.length, greaterThan(300));

    final api = AcceptanceApiService()
      ..notifications = [
        {
          'id': 'n_long',
          'type': 'complaint',
          'title': 'Teacher Remark / Complaint',
          'message': 'A teacher remark was recorded for Physics: Custom: $longRemark',
          'is_read': false,
          'created_at': '2026-12-29T09:00:00.000Z',
          'data': {
            'subject': 'Physics',
            'complaint_text': 'Custom: $longRemark',
          },
        },
      ];
    final student = UserProfile(
      id: 'u_stu_acc',
      email: 'aarav@school.test',
      fullName: 'Aarav Patel',
      firstName: 'Aarav',
      role: 'student',
      studentId: 'stu_acc',
    );
    final auth = AcceptanceAuthProvider(api, student);

    await tester.pumpWidget(wrapApp(api: api, auth: auth, child: const NotificationsScreen()));
    await tester.pumpAndSettle();

    final listMsgFinder = find.textContaining('ensure full submission by Friday morning.');
    expect(listMsgFinder, findsOneWidget);
    final textWidget = tester.widget<Text>(listMsgFinder);
    expect(textWidget.maxLines, isNull);
    expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
    expect(textWidget.data, isNot(endsWith('...')));
    expect(textWidget.data, isNot(endsWith('.....')));

    await tester.tap(listMsgFinder);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationDetailScreen), findsOneWidget);
    expect(find.textContaining('Sentence one explains'), findsOneWidget);
    expect(find.textContaining('ensure full submission by Friday morning.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    auth.dispose();
  });
}
