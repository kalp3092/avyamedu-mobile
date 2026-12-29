import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:avyamedu_mobile/providers/auth_provider.dart';
import 'package:avyamedu_mobile/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> makeUserJson({
    required String id,
    required String orgName,
    String role = 'student',
  }) {
    return {
      'id': id,
      'email': '$id@school.test',
      'role': role,
      'first_name': 'Test',
      'last_name': id,
      'full_name': 'Test $id',
      'preferred_language': 'en',
      'org_id': 'org_1',
      'org_name': orgName,
      'org_logo_url': 'https://cdn.test/logo.png',
    };
  }

  test('R2: loadSession hydrates cached user without blocking on network and reconciles asynchronously', () async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'tok_1',
      'refresh_token': 'ref_1',
      'user_profile': jsonEncode(makeUserJson(id: 'u1', orgName: 'Cached School')),
    });

    final meCompleter = Completer<http.Response>();
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me')) {
        return meCompleter.future;
      }
      if (req.url.path.endsWith('/auth/linked-profiles')) {
        return http.Response(jsonEncode({'profiles': []}), 200);
      }
      return http.Response('{}', 200);
    });

    await http.runWithClient(() async {
      final api = ApiService();
      final auth = AuthProvider(api);

      // Must complete immediately from local cache even though /auth/me has not resolved yet
      await auth.loadSession().timeout(const Duration(milliseconds: 500));

      expect(auth.isAuthenticated, isTrue);
      expect(auth.user?.orgName, 'Cached School');

      // Complete /auth/me with fresh org_name
      meCompleter.complete(
        http.Response(
          jsonEncode({'user': makeUserJson(id: 'u1', orgName: 'Fresh Server School')}),
          200,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(auth.user?.orgName, 'Fresh Server School');
      auth.dispose();
    }, () => mockClient);
  });

  test('R2: refreshProfile updates _user, user_profile, and saved_accounts on 200', () async {
    final u1 = makeUserJson(id: 'u1', orgName: 'Old School', role: 'teacher');
    final u2 = makeUserJson(id: 'u2', orgName: 'Other Org', role: 'admin');

    SharedPreferences.setMockInitialValues({
      'access_token': 'tok_1',
      'refresh_token': 'ref_1',
      'user_profile': jsonEncode(u1),
      'saved_accounts': jsonEncode([
        {'access': 'tok_1', 'refresh': 'ref_1', 'user': u1},
        {'access': 'tok_2', 'refresh': 'ref_2', 'user': u2},
      ]),
    });

    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me')) {
        return http.Response(
          jsonEncode({
            'user': makeUserJson(id: 'u1', orgName: 'Updated School', role: 'teacher'),
            'org_name': 'Updated School',
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/auth/linked-profiles')) {
        return http.Response(jsonEncode({'profiles': []}), 200);
      }
      return http.Response('{}', 200);
    });

    await http.runWithClient(() async {
      final api = ApiService();
      final auth = AuthProvider(api);
      await auth.loadSession();
      await auth.refreshProfile();

      expect(auth.user?.orgName, 'Updated School');

      final prefs = await SharedPreferences.getInstance();
      final storedProfile = jsonDecode(prefs.getString('user_profile')!) as Map<String, dynamic>;
      expect(storedProfile['org_name'], 'Updated School');

      final savedList = (jsonDecode(prefs.getString('saved_accounts')!) as List).cast<Map<String, dynamic>>();
      final savedU1 = savedList.firstWhere((e) => e['user']['id'] == 'u1');
      final savedU2 = savedList.firstWhere((e) => e['user']['id'] == 'u2');
      expect(savedU1['user']['org_name'], 'Updated School');
      expect(savedU2['user']['org_name'], 'Other Org');

      auth.dispose();
    }, () => mockClient);
  });

  test('R2: refreshProfile never logs out on SocketException, 503, or bounded timeout', () async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'tok_1',
      'refresh_token': 'ref_1',
      'user_profile': jsonEncode(makeUserJson(id: 'u1', orgName: 'Stable School')),
    });

    int mode = 0; // 0 = SocketException, 1 = 503, 2 = hang > 4s
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me')) {
        if (mode == 0) throw const SocketException('Offline');
        if (mode == 1) return http.Response('Service Unavailable', 503);
        await Future<void>.delayed(const Duration(seconds: 10));
        return http.Response('{}', 200);
      }
      return http.Response(jsonEncode({'profiles': []}), 200);
    });

    await http.runWithClient(() async {
      final api = ApiService();
      final auth = AuthProvider(api);
      await auth.loadSession();

      // Offline SocketException
      await auth.refreshProfile();
      expect(auth.isAuthenticated, isTrue);
      expect(auth.user?.orgName, 'Stable School');

      // Transient 503
      mode = 1;
      await auth.refreshProfile();
      expect(auth.isAuthenticated, isTrue);
      expect(auth.user?.orgName, 'Stable School');

      // Bounded timeout (~4s): must complete before 6s without logging out
      mode = 2;
      await auth.refreshProfile().timeout(const Duration(seconds: 6));
      expect(auth.isAuthenticated, isTrue);
      expect(auth.user?.orgName, 'Stable School');
      expect(api.token, 'tok_1');

      auth.dispose();
    }, () => mockClient);
  });

  test('R2: switchToAccount restores account and refreshes profile org_name', () async {
    final u1 = makeUserJson(id: 'u1', orgName: 'School A', role: 'teacher');
    final u2 = makeUserJson(id: 'u2', orgName: 'Stale School B', role: 'admin');

    SharedPreferences.setMockInitialValues({
      'access_token': 'tok_1',
      'refresh_token': 'ref_1',
      'user_profile': jsonEncode(u1),
      'saved_accounts': jsonEncode([
        {'access': 'tok_1', 'refresh': 'ref_1', 'user': u1},
        {'access': 'tok_2', 'refresh': 'ref_2', 'user': u2},
      ]),
    });

    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me')) {
        final authHeader = req.headers['Authorization'] ?? '';
        if (authHeader.contains('tok_2')) {
          return http.Response(
            jsonEncode({'user': makeUserJson(id: 'u2', orgName: 'Live School B', role: 'admin')}),
            200,
          );
        }
        return http.Response(jsonEncode({'user': u1}), 200);
      }
      return http.Response(jsonEncode({'profiles': []}), 200);
    });

    await http.runWithClient(() async {
      final api = ApiService();
      final auth = AuthProvider(api);
      await auth.loadSession();

      final switched = await auth.switchToAccount('u2');
      expect(switched, isTrue);
      expect(auth.user?.id, 'u2');

      // Allow the triggered refreshProfile() to settle
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(auth.user?.orgName, 'Live School B');

      auth.dispose();
    }, () => mockClient);
  });

  test('R1: updateCredentials updates tokens, _user, user_profile, saved_accounts, and linkedProfiles on 200', () async {
    final initialUser = makeUserJson(id: 'u1', orgName: 'School A', role: 'student');
    SharedPreferences.setMockInitialValues({
      'access_token': 'old_acc',
      'refresh_token': 'old_ref',
      'user_profile': jsonEncode(initialUser),
      'saved_accounts': jsonEncode([
        {'access': 'old_acc', 'refresh': 'old_ref', 'user': initialUser},
      ]),
    });

    bool linkedProfilesCalled = false;
    Map<String, dynamic>? sentBody;

    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me/credentials') && req.method == 'PUT') {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        final updated = {
          ...initialUser,
          'first_name': 'Updated',
          'last_name': 'Student',
          'full_name': 'Updated Student',
          'email': 'new@school.test',
          'phone': '9876543210',
        };
        return http.Response(
          jsonEncode({
            'detail': 'Credentials updated successfully.',
            'user': updated,
            'access': 'new_acc',
            'refresh': 'new_ref',
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/auth/linked-profiles')) {
        linkedProfilesCalled = true;
        return http.Response(jsonEncode({'profiles': [{'id': 'u2', 'role': 'student'}]}), 200);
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

      final err = await auth.updateCredentials(
        firstName: 'Updated',
        lastName: 'Student',
        email: 'NEW@SCHOOL.TEST',
        phone: '9876543210',
        currentPassword: 'oldpassword',
        newPassword: 'newpassword123',
      );

      expect(err, isNull);
      expect(sentBody?['email'], 'new@school.test');
      expect(sentBody?['phone'], '9876543210');
      expect(sentBody?['current_password'], 'oldpassword');
      expect(sentBody?['new_password'], 'newpassword123');
      expect(api.token, 'new_acc');
      expect(api.refreshToken, 'new_ref');
      expect(auth.user?.email, 'new@school.test');
      expect(auth.user?.phone, '9876543210');

      final prefs = await SharedPreferences.getInstance();
      final stored = jsonDecode(prefs.getString('user_profile')!) as Map<String, dynamic>;
      expect(stored['email'], 'new@school.test');
      final saved = (jsonDecode(prefs.getString('saved_accounts')!) as List).first as Map<String, dynamic>;
      expect(saved['access'], 'new_acc');
      expect(saved['user']['email'], 'new@school.test');

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(linkedProfilesCalled, isTrue);

      auth.dispose();
    }, () => mockClient);
  });

  test('R1: updateCredentials returns server error message on 400 and 409 without mutating session', () async {
    final initialUser = makeUserJson(id: 'u1', orgName: 'School A', role: 'student');
    SharedPreferences.setMockInitialValues({
      'access_token': 'acc_1',
      'refresh_token': 'ref_1',
      'user_profile': jsonEncode(initialUser),
    });

    int statusToReturn = 400;
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/me/credentials') && req.method == 'PUT') {
        if (statusToReturn == 400) {
          return http.Response(jsonEncode({'detail': 'Incorrect current password.'}), 400);
        }
        return http.Response(jsonEncode({'detail': 'An account with this email already exists.'}), 409);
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

      final err400 = await auth.updateCredentials(email: 'a@b.com', currentPassword: 'wrong');
      expect(err400, 'Incorrect current password.');
      expect(auth.user?.email, 'u1@school.test');
      expect(api.token, 'acc_1');

      statusToReturn = 409;
      final err409 = await auth.updateCredentials(email: 'dup@b.com', currentPassword: 'right');
      expect(err409, 'An account with this email already exists.');
      expect(auth.user?.email, 'u1@school.test');

      auth.dispose();
    }, () => mockClient);
  });
}
