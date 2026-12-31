import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:avyamedu_mobile/l10n/generated/app_localizations.dart';
import 'package:avyamedu_mobile/providers/auth_provider.dart';
import 'package:avyamedu_mobile/screens/teacher/teacher_dashboard.dart';
import 'package:avyamedu_mobile/services/api_service.dart';
import 'package:avyamedu_mobile/services/cache_service.dart';
import 'package:avyamedu_mobile/services/push_notification_service.dart';

class _DelayedOverrideApiService extends ApiService {
  @override
  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return super.get(path, params: params, timeout: timeout);
  }
}

class _TrackingGetApiService extends ApiService {
  int getCalls = 0;
  String? lastPath;
  Map<String, String>? lastParams;
  int nextStatusCode = 200;
  String nextBody = '[]';
  Map<String, String> nextHeaders = const {};

  @override
  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    getCalls += 1;
    lastPath = path;
    lastParams = params;
    return http.Response(nextBody, nextStatusCode, headers: nextHeaders);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  setUp(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await CacheService.clearAll();
    PushNotificationService.instance.stopInAppSync();
  });

  tearDown(() async {
    PushNotificationService.instance.stopInAppSync();
    await CacheService.clearAll();
  });

  Map<String, dynamic> makeUserJson({
    required String id,
    required String orgId,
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
      'org_id': orgId,
      'org_name': orgName,
    };
  }

  group('M3 CacheService scoping, touch, clearScope & clearAll', () {
    test('isolates both memory cache and SharedPreferences across (orgId, userId) scopes', () async {
      CacheService.setScope('u1', 'orgA');
      await CacheService.setJson('/classes', [
        {'id': 'c_orgA_u1'}
      ], etag: 'W/"a1"');

      CacheService.setScope('u2', 'orgB');
      expect(CacheService.getEntry('/classes'), isNull);
      await CacheService.setJson('/classes', [
        {'id': 'c_orgB_u2'}
      ], etag: 'W/"b2"');

      // Switch back to orgA/u1 -> preserves its own cached entry
      CacheService.setScope('u1', 'orgA');
      final entryA = CacheService.getEntry('/classes');
      expect(entryA, isNotNull);
      expect(entryA!.etag, 'W/"a1"');
      expect((entryA.data as List).first['id'], 'c_orgA_u1');

      // Verify SharedPreferences stores separate scoped keys
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('cache_orgA_u1_/classes'), isTrue);
      expect(prefs.containsKey('cache_orgB_u2_/classes'), isTrue);

      // clearScope() resets active scope prefix without wiping persisted sibling entries
      CacheService.clearScope();
      expect(CacheService.currentScopePrefix, 'none_anon_');
      expect(CacheService.getEntry('/classes'), isNull);
      expect(prefs.containsKey('cache_orgA_u1_/classes'), isTrue);

      // clearAll() removes all cached entries across all scopes
      await CacheService.clearAll();
      expect(prefs.containsKey('cache_orgA_u1_/classes'), isFalse);
      expect(prefs.containsKey('cache_orgB_u2_/classes'), isFalse);
      CacheService.setScope('u1', 'orgA');
      expect(CacheService.getEntry('/classes'), isNull);
    });

    test('touch() refreshes savedAt without clearing payload or etag', () async {
      CacheService.setScope('u1', 'orgA');
      final oldTimestamp = DateTime.now().millisecondsSinceEpoch - 60000;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cache_orgA_u1_/notifications',
        jsonEncode({
          '__saved_at': oldTimestamp,
          '__etag': 'W/"notif-1"',
          '__data': [
            {'id': 'n1', 'title': 'Notice'}
          ],
        }),
      );

      // Hydrate from SharedPreferences into memory
      final before = CacheService.getEntry('/notifications');
      expect(before, isNotNull);
      expect(before!.savedAt, oldTimestamp);
      expect(before.etag, 'W/"notif-1"');

      // Within short maxAge it is expired before touch
      expect(CacheService.getEntry('/notifications', maxAge: const Duration(seconds: 10)), isNull);

      await CacheService.touch('/notifications');
      final after = CacheService.getEntry('/notifications', maxAge: const Duration(seconds: 10));
      expect(after, isNotNull);
      expect(after!.savedAt, greaterThan(oldTimestamp));
      expect(after.etag, 'W/"notif-1"');
      expect((after.data as List).first['title'], 'Notice');
    });
  });

  group('M3 ApiService.getCached freshFor, dedup, ETag/304, & invalidation', () {
    test('freshFor skips network completely and still invokes onCacheHit', () async {
      CacheService.setScope('u1', 'orgA');
      final api = _TrackingGetApiService()
        ..nextBody = jsonEncode([
          {'id': 'cls_1', 'grade': '10'}
        ])
        ..nextHeaders = const {'etag': 'W/"cls-1"'};

      final res1 = await api.getCached(
        '/classes',
        freshFor: const Duration(minutes: 2),
      );
      expect(res1.statusCode, 200);
      expect(api.getCalls, 1);

      dynamic hitPayload;
      final res2 = await api.getCached(
        '/classes',
        freshFor: const Duration(minutes: 2),
        onCacheHit: (data) => hitPayload = data,
      );
      expect(res2.statusCode, 200);
      expect(api.getCalls, 1, reason: 'freshFor cache hit must skip network');
      expect((hitPayload as List).first['id'], 'cls_1');
      expect((jsonDecode(res2.body) as List).first['id'], 'cls_1');
    });

    test('concurrent identical getCached calls deduplicate in-flight network requests', () async {
      CacheService.setScope('u1', 'orgA');
      int networkCalls = 0;
      final completer = Completer<http.Response>();

      final mockClient = MockClient((req) async {
        networkCalls += 1;
        return completer.future;
      });

      await http.runWithClient(() async {
        final api = ApiService();
        final f1 = api.getCached('/teachers/stats', params: {'period': 'week'});
        final f2 = api.getCached('/teachers/stats', params: {'period': 'week'});

        await Future<void>.delayed(Duration.zero);
        expect(networkCalls, 1, reason: 'Concurrent identical getCached calls must share 1 request');

        completer.complete(
          http.Response(jsonEncode({'total_students': 25}), 200, headers: {'etag': 'W/"ts-1"'}),
        );
        final results = await Future.wait([f1, f2]);
        expect(results[0].statusCode, 200);
        expect(results[1].statusCode, 200);
        expect(jsonDecode(results[0].body)['total_students'], 25);
        expect(jsonDecode(results[1].body)['total_students'], 25);
      }, () => mockClient);
    });

    test('stale entry sends If-None-Match and hydrates 304 -> 200 via both MockClient and subclass override', () async {
      // Part 1: Real ApiService.get + MockClient verifies If-None-Match HTTP header & 304 hydration
      CacheService.setScope('u1', 'orgA');
      final staleTs = DateTime.now().millisecondsSinceEpoch - 300000;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cache_orgA_u1_/results?grade=10',
        jsonEncode({
          '__saved_at': staleTs,
          '__etag': 'W/"res-etag-1"',
          '__data': [
            {'id': 'r1', 'percentage': 92}
          ],
        }),
      );

      final capturedHeaders = <Map<String, String>>[];
      final mockClient = MockClient((req) async {
        capturedHeaders.add(Map<String, String>.from(req.headers));
        return http.Response('', 304, headers: {'etag': 'W/"res-etag-1"'});
      });

      await http.runWithClient(() async {
        final api = ApiService();
        dynamic hitData;
        final res = await api.getCached(
          '/results',
          params: {'grade': '10'},
          freshFor: const Duration(seconds: 30),
          maxAge: const Duration(minutes: 30),
          onCacheHit: (d) => hitData = d,
        );

        expect(capturedHeaders.length, 1);
        expect(capturedHeaders.first['If-None-Match'], 'W/"res-etag-1"');
        expect(res.statusCode, 200);
        expect((hitData as List).first['percentage'], 92);
        expect((jsonDecode(res.body) as List).first['percentage'], 92);

        final refreshed = CacheService.getEntry('/results?grade=10');
        expect(refreshed, isNotNull);
        expect(refreshed!.savedAt, greaterThan(staleTs));
        expect(refreshed.etag, 'W/"res-etag-1"');
        expect((refreshed.data as List).first['percentage'], 92);
      }, () => mockClient);

      // Part 2: Subclass overriding ApiService.get (like FakeApiService / AcceptanceApiService)
      // still receives get() call and 304 resolves cached 200 cleanly without breaking signature
      final subApi = _TrackingGetApiService()
        ..nextStatusCode = 304
        ..nextBody = '';
      final subRes = await subApi.getCached(
        '/results',
        params: {'grade': '10'},
        forceRefresh: false,
        freshFor: Duration.zero,
      );
      expect(subApi.getCalls, 1);
      expect(subApi.lastPath, '/results');
      expect(subApi.lastParams, {'grade': '10'});
      expect(subRes.statusCode, 200);
      expect((jsonDecode(subRes.body) as List).first['percentage'], 92);
    });

    test('mutations invalidate matching route prefixes while POST /notifications/device-token preserves caches', () async {
      CacheService.setScope('u1', 'orgA');
      await CacheService.setJson('/attendance?grade=10', [{'id': 'a1'}]);
      await CacheService.setJson('/students/stu_1/stats', {'total_points': 10});
      await CacheService.setJson('/teachers/stats', {'total_students': 20});
      await CacheService.setJson('/homework', [{'id': 'hw1'}]);

      final mockClient = MockClient((req) async => http.Response('{"ok":true}', 200));

      await http.runWithClient(() async {
        final api = ApiService();

        // POST /notifications/device-token must NOT wipe cold-start caches
        await api.post('/notifications/device-token', {'token': 'fcm_123'});
        expect(CacheService.getEntry('/attendance?grade=10'), isNotNull);
        expect(CacheService.getEntry('/students/stu_1/stats'), isNotNull);
        expect(CacheService.getEntry('/homework'), isNotNull);

        // POST /attendance invalidates /attendance, /students, /teachers/stats (leaves /homework intact)
        await api.post('/attendance', {'entries': []});
        expect(CacheService.getEntry('/attendance?grade=10'), isNull);
        expect(CacheService.getEntry('/students/stu_1/stats'), isNull);
        expect(CacheService.getEntry('/teachers/stats'), isNull);
        expect(CacheService.getEntry('/homework'), isNotNull);

        // PUT / PATCH / DELETE invalidate matching prefixes
        await CacheService.setJson('/homework?grade=10', [{'id': 'hw2'}]);
        await api.patch('/homework/hw2', {'title': 'Updated'});
        expect(CacheService.getEntry('/homework'), isNull);
        expect(CacheService.getEntry('/homework?grade=10'), isNull);

        await CacheService.setJson('/announcements', [{'id': 'ann1'}]);
        await api.put('/announcements/ann1', {'title': 'Edited'});
        expect(CacheService.getEntry('/announcements'), isNull);

        await CacheService.setJson('/academics/tests', [{'id': 't1'}]);
        await api.delete('/academics/tests/t1');
        expect(CacheService.getEntry('/academics/tests'), isNull);
      }, () => mockClient);
    });
  });

  group('M3 AuthProvider lifecycle throttling, dedup & scoped switching', () {
    test('throttles resumed refresh within 2m cooldown, deduplicates concurrent refreshProfile, preserves sibling caches on switch, and clears all on logout', () async {
      final u1 = makeUserJson(id: 'u1', orgId: 'orgA', orgName: 'School A');
      final u2 = makeUserJson(id: 'u2', orgId: 'orgB', orgName: 'School B', role: 'teacher');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', 'tok_1');
      await prefs.setString('refresh_token', 'ref_1');
      await prefs.setString('user_profile', jsonEncode(u1));
      await prefs.setString(
        'saved_accounts',
        jsonEncode([
          {'access': 'tok_1', 'refresh': 'ref_1', 'user': u1},
          {'access': 'tok_2', 'refresh': 'ref_2', 'user': u2},
        ]),
      );

      int meCalls = 0;
      Completer<http.Response>? heldMeCompleter;

      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/auth/me')) {
          meCalls += 1;
          if (heldMeCompleter != null) {
            return heldMeCompleter!.future;
          }
          final authHdr = req.headers['Authorization'] ?? '';
          final user = authHdr.contains('tok_2') ? u2 : u1;
          return http.Response(jsonEncode({'user': user}), 200);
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
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(meCalls, 1);

        // Seed scoped cache for u1/orgA
        await CacheService.setJson('/classes', [{'id': 'c_u1'}]);

        // Lifecycle paused -> resumed within 2-minute cooldown must NOT re-fetch /auth/me
        auth.didChangeAppLifecycleState(AppLifecycleState.paused);
        auth.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(meCalls, 1, reason: 'Resumed within 2m cooldown must skip /auth/me');

        // Concurrent refreshProfile() calls must deduplicate to 1 /auth/me call
        heldMeCompleter = Completer<http.Response>();
        final r1 = auth.refreshProfile();
        final r2 = auth.refreshProfile();
        await Future<void>.delayed(Duration.zero);
        expect(meCalls, 2);
        heldMeCompleter!.complete(http.Response(jsonEncode({'user': u1}), 200));
        await Future.wait([r1, r2]);
        heldMeCompleter = null;
        expect(meCalls, 2);

        // switchToAccount switches CacheService scope to orgB/u2 without wiping orgA/u1 cache
        final switched = await auth.switchToAccount('u2');
        expect(switched, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(CacheService.currentUserId, 'u2');
        expect(CacheService.currentOrgId, 'orgB');
        await CacheService.setJson('/classes', [{'id': 'c_u2'}]);

        // Switch back to u1 -> u1's cached /classes is still preserved
        await auth.switchToAccount('u1');
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(CacheService.currentUserId, 'u1');
        expect(CacheService.currentOrgId, 'orgA');
        expect((CacheService.getJson('/classes') as List).first['id'], 'c_u1');

        // logout() calls CacheService.clearAll() wiping all scopes
        await auth.logout();
        CacheService.setScope('u1', 'orgA');
        expect(CacheService.getEntry('/classes'), isNull);
        CacheService.setScope('u2', 'orgB');
        expect(CacheService.getEntry('/classes'), isNull);

        auth.dispose();
      }, () => mockClient);
    });
  });

  group('M3 PushNotificationService token dedup & lifecycle timer', () {
    test('syncDeviceToken skips duplicate (userId, token) and re-sends on token or user change', () async {
      int postCalls = 0;
      final postedBodies = <Map<String, dynamic>>[];

      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/notifications/device-token') && req.method == 'POST') {
          postCalls += 1;
          postedBodies.add(Map<String, dynamic>.from(jsonDecode(req.body) as Map));
          return http.Response(jsonEncode({'detail': 'Device token registered'}), 200);
        }
        return http.Response('{}', 200);
      });

      await http.runWithClient(() async {
        final api = ApiService();
        final push = PushNotificationService.instance;

        // First sync for u1 with token A -> sends POST
        final first = await push.syncDeviceToken(api, 'fcm_A', userId: 'u1');
        expect(first, isTrue);
        expect(postCalls, 1);

        // Repeat sync for same (u1, fcm_A) -> skipped
        final second = await push.syncDeviceToken(api, 'fcm_A', userId: 'u1');
        expect(second, isFalse);
        expect(postCalls, 1);

        // Different user u2 with same device token -> sends POST
        final diffUser = await push.syncDeviceToken(api, 'fcm_A', userId: 'u2');
        expect(diffUser, isTrue);
        expect(postCalls, 2);

        // Same user u1 with rotated token fcm_B -> sends POST
        final rotated = await push.syncDeviceToken(api, 'fcm_B', userId: 'u1');
        expect(rotated, isTrue);
        expect(postCalls, 3);
        expect(postedBodies.last['token'], 'fcm_B');
      }, () => mockClient);
    });

    test('startInAppSync handles lifecycleState == null and pauses/resumes sync timer cleanly', () async {
      final push = PushNotificationService.instance;
      final api = _TrackingGetApiService();

      // In widget tests lifecycleState starts as null (cold start) -> timer starts safely
      expect(WidgetsBinding.instance.lifecycleState, isNull);
      push.startInAppSync(api);
      expect(push.hasActiveSyncTimer, isTrue);

      // Backgrounding cancels the timer
      push.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(push.hasActiveSyncTimer, isFalse);

      push.didChangeAppLifecycleState(AppLifecycleState.inactive);
      expect(push.hasActiveSyncTimer, isFalse);

      // Resuming restarts the timer
      push.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(push.hasActiveSyncTimer, isTrue);

      push.stopInAppSync();
      expect(push.hasActiveSyncTimer, isFalse);
    });
  });

  group('M3-Gate2 regressions', () {
    testWidgets('TeacherDashboard mounts cleanly without InheritedWidget error when /teachers/stats is already cached', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final teacherJson = makeUserJson(
        id: 'u_tch_cached',
        orgId: 'orgA',
        orgName: 'School A',
        role: 'teacher',
      )
        ..['assigned_classes'] = ['10-A']
        ..['subjects'] = ['Math'];
      await prefs.setString('access_token', 'tok_t');
      await prefs.setString('user_profile', jsonEncode(teacherJson));

      CacheService.setScope('u_tch_cached', 'orgA');
      await CacheService.setJson('/teachers/stats', {
        'total_students': 20,
        'attendance_rate': 95.0,
        'attendance_warnings': [
          {'name': 'Student A', 'rate': '50%'},
        ],
        'weekly_attendance': [],
        'class_subject_performance': [],
        'today_schedule': [],
      });

      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/auth/me')) {
          return http.Response(jsonEncode({'user': teacherJson}), 200);
        }
        if (req.url.path.endsWith('/auth/linked-profiles')) {
          return http.Response(jsonEncode({'profiles': []}), 200);
        }
        if (req.url.path.endsWith('/notifications/unread-count')) {
          return http.Response(jsonEncode({'count': 0}), 200);
        }
        if (req.url.path.endsWith('/schedules/active-now')) {
          return http.Response('null', 200);
        }
        if (req.url.path.endsWith('/attendance/today-summary')) {
          return http.Response(jsonEncode({'present': 0, 'absent': 0}), 200);
        }
        return http.Response('[]', 200);
      });

      await http.runWithClient(() async {
        final api = ApiService();
        await api.init();
        final auth = AuthProvider(api);
        await auth.loadSession();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiService>.value(value: api),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: [Locale('en'), Locale('gu')],
              home: TeacherDashboard(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        auth.dispose();
      }, () => mockClient);
    });

    test('syncDeviceToken re-registers token when switching u1 -> u2 -> u1 on the same device', () async {
      String? serverTokenOwner;
      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/notifications/device-token') && req.method == 'POST') {
          final authHdr = req.headers['Authorization'] ?? '';
          serverTokenOwner = authHdr.replaceFirst('Bearer tok_', '');
          return http.Response(jsonEncode({'detail': 'Device token registered'}), 200);
        }
        return http.Response('{}', 200);
      });

      await http.runWithClient(() async {
        final api = ApiService();
        final push = PushNotificationService.instance;

        await api.setTokens(access: 'tok_u1');
        expect(await push.syncDeviceToken(api, 'fcm_device_1', userId: 'u1'), isTrue);
        expect(serverTokenOwner, 'u1');

        await api.setTokens(access: 'tok_u2');
        expect(await push.syncDeviceToken(api, 'fcm_device_1', userId: 'u2'), isTrue);
        expect(serverTokenOwner, 'u2');

        // Switching back to u1 must re-register so backend restores u1.fcm_token
        await api.setTokens(access: 'tok_u1');
        final reRegistered = await push.syncDeviceToken(api, 'fcm_device_1', userId: 'u1');
        expect(reRegistered, isTrue);
        expect(serverTokenOwner, 'u1');
      }, () => mockClient);
    });

    test('ApiService._pendingExtraHeaders does not leak If-None-Match onto concurrent requests during delayed subclass get()', () async {
      CacheService.setScope('u1', 'orgA');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cache_orgA_u1_/classes',
        jsonEncode({
          '__saved_at': DateTime.now().millisecondsSinceEpoch - 600000,
          '__etag': 'W/"c1"',
          '__data': [
            {'id': 'c1'}
          ],
        }),
      );
      await CacheService.init();

      Map<String, String>? postHeaders;
      final mockClient = MockClient((req) async {
        if (req.method == 'POST') {
          postHeaders = Map<String, String>.from(req.headers);
          return http.Response('{"ok":true}', 200);
        }
        return http.Response('', 304, headers: {'etag': 'W/"c1"'});
      });

      await http.runWithClient(() async {
        final api = _DelayedOverrideApiService();
        final f1 = api.getCached('/classes', freshFor: Duration.zero);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        final f2 = api.post('/homework', {'title': 'HW'});
        await Future.wait([f1, f2]);
        expect(postHeaders?['If-None-Match'], isNull);
      }, () => mockClient);
    });
  });
}
