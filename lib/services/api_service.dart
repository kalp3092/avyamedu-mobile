import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import 'cache_service.dart';

class _OneShotHeaders {
  Map<String, String>? headers;
  _OneShotHeaders(this.headers);

  Map<String, String>? take() {
    final value = headers;
    headers = null;
    return value;
  }
}

class ApiService {
  static final Object _extraHeadersZoneKey = Object();

  String? _token;
  String? _refreshToken;
  Map<String, String>? _pendingExtraHeaders;
  final Map<String, Future<http.Response>> _inFlightGets = {};

  // Several requests can 401 at once (e.g. on app launch). The backend enforces
  // a single active access token per device and each refresh call overwrites it,
  // so independent concurrent refreshes would stomp on each other's tokens and
  // whichever retry used the now-stale one would 401 again. Sharing one in-flight
  // refresh future means every concurrent 401 waits for the same new token.
  Future<bool>? _refreshFuture;
  bool _lastRefreshWasAuthFailure = false;

  String? get refreshToken => _refreshToken;
  String? get token => _token;
  bool get lastRefreshWasDefinitiveAuthFailure => _lastRefreshWasAuthFailure;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('access_token');
    _refreshToken = prefs.getString('refresh_token');
  }

  Future<void> setTokens({String? access, String? refresh}) async {
    _token = access;
    _refreshToken = refresh;
    if (access != null) {
      _lastRefreshWasAuthFailure = false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (access != null) {
      await prefs.setString('access_token', access);
    } else {
      await prefs.remove('access_token');
    }
    if (refresh != null) {
      await prefs.setString('refresh_token', refresh);
    } else {
      await prefs.remove('refresh_token');
    }
  }

  // Fires true when the backend returns 426 — the app version is too old.
  // main.dart listens and overlays ForceUpdateScreen on top of everything.
  final forceUpdateRequired = ValueNotifier<bool>(false);

  Map<String, String>? _consumePendingExtraHeaders() {
    final fromZone = Zone.current[_extraHeadersZoneKey];
    if (fromZone is _OneShotHeaders) {
      return fromZone.take();
    }
    final pending = _pendingExtraHeaders;
    _pendingExtraHeaders = null;
    return pending;
  }

  Map<String, String> _headers([Map<String, String>? extra]) {
    final resolvedExtra = extra ?? _consumePendingExtraHeaders();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-App-Version': AppConstants.appVersion,
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    if (resolvedExtra != null && resolvedExtra.isNotEmpty) {
      headers.addAll(resolvedExtra);
    }
    return headers;
  }

  // Access tokens are short-lived (60 min) regardless of "remember me" — that
  // flag only controls how long the *refresh* token lasts server-side. This
  // wrapper transparently exchanges the refresh token for a new access token
  // on a 401 and retries once, so a "remembered" session actually stays
  // logged in instead of failing every request after an hour.
  // 426 means the app version is too old — signal the UI to force an update.
  Future<http.Response> _withAuthRetry(Future<http.Response> Function() request) async {
    var response = await request();
    if (response.statusCode == 426) {
      forceUpdateRequired.value = true;
      return response;
    }
    if (response.statusCode == 401 && await _tryRefresh()) {
      response = await request();
    }
    return response;
  }

  Future<bool> _tryRefresh() {
    return _refreshFuture ??= _doRefresh().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<bool> _doRefresh() async {
    if (_refreshToken == null || _refreshToken!.isEmpty) {
      _lastRefreshWasAuthFailure = true;
      return false;
    }
    _lastRefreshWasAuthFailure = false;
    try {
      final res = await http
          .post(
            Uri.parse('${AppConstants.baseUrl}/auth/token/refresh'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': _refreshToken}),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final newAccess = data['access']?.toString();
        final newRefresh = data['refresh']?.toString() ?? _refreshToken;
        if (newAccess != null && newAccess.isNotEmpty) {
          await setTokens(access: newAccess, refresh: newRefresh);
          return true;
        }
      } else if (res.statusCode == 401) {
        _lastRefreshWasAuthFailure = true;
      }
    } catch (e) {
      print('Token refresh failed: $e');
    }
    return false;
  }

  Future<http.Response> get(String path, {Map<String, String>? params, Duration? timeout}) async {
    Uri uri = Uri.parse('${AppConstants.baseUrl}$path');
    if (params != null) {
      uri = uri.replace(queryParameters: params);
    }
    final extraHeaders = _consumePendingExtraHeaders();
    final future = _withAuthRetry(() => http.get(uri, headers: _headers(extraHeaders)));
    if (timeout != null) {
      return future.timeout(timeout);
    }
    return future;
  }

  String _buildCacheKey(String path, Map<String, String>? params, String? customCacheKey) {
    if (customCacheKey != null) return customCacheKey;
    if (params == null || params.isEmpty) return path;
    final sorted = params.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return '$path?${sorted.map((e) => "${e.key}=${e.value}").join("&")}';
  }

  String? _extractEtag(Map<String, String> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'etag' && entry.value.isNotEmpty) {
        return entry.value;
      }
    }
    return null;
  }

  http.Response _jsonResponse(dynamic data, {String? etag}) {
    final headers = <String, String>{
      'content-type': 'application/json; charset=utf-8',
      if (etag != null && etag.isNotEmpty) 'etag': etag,
    };
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      200,
      headers: headers,
    );
  }

  /// Fresh-first + Stale-While-Revalidate + Conditional ETag GET request.
  /// 1. If [!forceRefresh] and [freshFor] > 0 and a fresh entry exists, returns
  ///    cached 200 immediately without hitting the network.
  /// 2. Deduplicates concurrent identical requests via [_inFlightGets].
  /// 3. Emits [onCacheHit] immediately on stale/offline hit and sends `If-None-Match`
  ///    when a cached ETag is present.
  /// 4. On 304 Not Modified, touches cache timestamp and returns cached 200.
  /// 5. Returns cached data gracefully if offline or network error occurs.
  Future<http.Response> getCached(
    String path, {
    Map<String, String>? params,
    String? customCacheKey,
    Duration? maxAge,
    Duration? freshFor,
    bool forceRefresh = false,
    void Function(dynamic cachedData)? onCacheHit,
  }) async {
    final cacheKey = _buildCacheKey(path, params, customCacheKey);

    if (!forceRefresh && freshFor != null && freshFor > Duration.zero) {
      final freshEntry = CacheService.getEntry(cacheKey, maxAge: freshFor);
      if (freshEntry != null) {
        if (onCacheHit != null) {
          try {
            onCacheHit(freshEntry.data);
          } catch (e) {
            print('Error in onCacheHit callback: $e');
          }
        }
        return _jsonResponse(freshEntry.data, etag: freshEntry.etag);
      }
    }

    final cached = forceRefresh ? null : CacheService.getEntry(cacheKey, maxAge: maxAge);
    if (cached != null && onCacheHit != null) {
      try {
        onCacheHit(cached.data);
      } catch (e) {
        print('Error in onCacheHit callback: $e');
      }
    }

    final inflightKey = '${CacheService.currentScopePrefix}$cacheKey${forceRefresh ? "|force" : ""}';
    final existing = _inFlightGets[inflightKey];
    if (existing != null) {
      return existing;
    }

    final future = () async {
      try {
        final extra = (!forceRefresh && cached?.etag != null && cached!.etag!.isNotEmpty)
            ? <String, String>{'If-None-Match': cached.etag!}
            : null;
        final http.Response res;
        if (extra == null) {
          res = await get(path, params: params);
        } else {
          final Future<http.Response> future;
          _pendingExtraHeaders = extra;
          try {
            future = runZoned(
              () => get(path, params: params),
              zoneValues: {_extraHeadersZoneKey: _OneShotHeaders(extra)},
            );
          } finally {
            _pendingExtraHeaders = null;
          }
          res = await future;
        }

        if (res.statusCode == 304 && cached != null) {
          await CacheService.touch(cacheKey);
          return _jsonResponse(cached.data, etag: cached.etag);
        }

        if (res.statusCode == 200) {
          try {
            final data = jsonDecode(res.body);
            final etag = _extractEtag(res.headers);
            await CacheService.setJson(cacheKey, data, etag: etag);
          } catch (_) {}
        }
        return res;
      } catch (e) {
        final fallback = cached ?? CacheService.getEntry(cacheKey, maxAge: maxAge);
        if (fallback != null) {
          return _jsonResponse(fallback.data, etag: fallback.etag);
        }
        rethrow;
      }
    }().whenComplete(() {
      _inFlightGets.remove(inflightKey);
    });

    _inFlightGets[inflightKey] = future;
    return future;
  }

  Future<void> _invalidateForMutation(String path) async {
    final cleanPath = path.split('?').first;
    if (cleanPath == '/notifications/device-token' || cleanPath == '/upload/sign') {
      return;
    }
    final prefixes = <String>{};
    if (cleanPath.startsWith('/attendance')) {
      prefixes.addAll([
        '/attendance',
        '/students',
        '/teachers/stats',
        '/admin/analytics',
        '/admin/reports',
        '/admin/statistics',
        '/leave',
      ]);
    } else if (cleanPath.startsWith('/results')) {
      prefixes.addAll([
        '/results',
        '/students',
        '/teachers/stats',
        '/admin/analytics',
        '/admin/reports',
        '/admin/statistics',
      ]);
    } else if (cleanPath.startsWith('/homework')) {
      prefixes.add('/homework');
    } else if (cleanPath.startsWith('/schedules')) {
      prefixes.addAll(['/schedules', '/teachers/stats']);
    } else if (cleanPath.startsWith('/leave')) {
      prefixes.addAll(['/leave', '/attendance', '/teachers/stats']);
    } else if (cleanPath.startsWith('/academics')) {
      prefixes.add('/academics');
    } else if (cleanPath.startsWith('/announcements')) {
      prefixes.add('/announcements');
    } else if (cleanPath.startsWith('/students')) {
      prefixes.addAll(['/students', '/classes', '/teachers/stats', '/admin/analytics', '/admin/reports']);
    } else if (cleanPath.startsWith('/teachers')) {
      prefixes.addAll(['/teachers', '/classes', '/admin/analytics']);
    } else if (cleanPath.startsWith('/classes')) {
      prefixes.addAll(['/classes', '/attendance', '/teachers']);
    } else if (cleanPath.startsWith('/notifications')) {
      prefixes.add('/notifications');
    } else if (cleanPath.startsWith('/chat')) {
      prefixes.add('/chat');
    } else if (cleanPath.startsWith('/superadmin')) {
      prefixes.add('/superadmin');
    } else {
      final segments = cleanPath.split('/').where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) {
        prefixes.add('/${segments.first}');
      }
    }

    for (final prefix in prefixes) {
      await CacheService.removeByRoutePrefix(prefix);
    }
  }

  Future<http.Response> post(String path, Map<String, dynamic> body) async {
    final res = await _withAuthRetry(() => http.post(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
          body: jsonEncode(body),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  Future<http.Response> patch(String path, Map<String, dynamic> body) async {
    final res = await _withAuthRetry(() => http.patch(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
          body: jsonEncode(body),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  // For endpoints that expect a raw JSON array as the request body (e.g. bulk-create routes).
  Future<http.Response> postList(String path, List<dynamic> body) async {
    final res = await _withAuthRetry(() => http.post(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
          body: jsonEncode(body),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  Future<http.Response> put(String path, Map<String, dynamic> body) async {
    final res = await _withAuthRetry(() => http.put(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
          body: jsonEncode(body),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  Future<http.Response> delete(String path) async {
    final res = await _withAuthRetry(() => http.delete(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  Future<http.Response> deleteWithBody(String path, Map<String, dynamic> body) async {
    final res = await _withAuthRetry(() => http.delete(
          Uri.parse('${AppConstants.baseUrl}$path'),
          headers: _headers(),
          body: jsonEncode(body),
        ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _invalidateForMutation(path);
    }
    return res;
  }

  // Auth helper - backend expects {identifier, password, remember_me, user_id?} JSON at /auth/login.
  // remember_me extends the refresh token's validity from the default 7 days to 30.
  Future<http.Response> login(String identifier, String password, {bool rememberMe = false, String? userId}) async {
    final payload = <String, dynamic>{
      'identifier': identifier,
      'password': password,
      'remember_me': rememberMe,
    };
    if (userId != null && userId.isNotEmpty) {
      payload['user_id'] = userId;
    }
    return await http.post(
      Uri.parse('${AppConstants.baseUrl}/auth/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(payload),
    );
  }

  // Uploads a file (bytes + filename) and returns the parsed {url, filename} JSON map.
  Future<Map<String, dynamic>> uploadFile(List<int> bytes, String filename) async {
    if (bytes.length > AppConstants.maxUploadBytes) {
      throw Exception('File size exceeds 2 MB limit. Please compress the file before uploading.');
    }
    final uri = Uri.parse('${AppConstants.baseUrl}/upload');
    final request = http.MultipartRequest('POST', uri);
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode != 200) {
      throw Exception('Upload failed: ${response.statusCode} ${response.body}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadOrgLogo(List<int> bytes, String filename) async {
    if (bytes.length > AppConstants.maxUploadBytes) {
      throw Exception('Logo image must be 2 MB or smaller.');
    }
    final uri = Uri.parse('${AppConstants.baseUrl}/organizations/me/logo');
    final request = http.MultipartRequest('POST', uri);
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode != 200) {
      throw Exception('Logo upload failed: ${response.statusCode} ${response.body}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Requests a short-lived (5 min), file-scoped signed URL from the backend
  /// so that external apps/viewers can open the document without exposing
  /// the user's primary login token.
  Future<String> getSignedFileUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (!trimmed.contains('/upload/file')) {
      return trimmed;
    }

    try {
      final res = await post('/upload/sign', {'url': trimmed});
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['url'] is String) {
          return data['url'] as String;
        }
      }
    } catch (e) {
      debugPrint('Failed to get signed file URL: $e');
    }
    return trimmed;
  }

  /// Resolves any relative URL to the API origin, gets a signed download link if needed,
  /// and opens it in an external application (PDF viewer, browser, etc.).
  Future<bool> launchAttachmentUrl(String rawUrl, {LaunchMode mode = LaunchMode.externalApplication}) async {
    String resolved = rawUrl.trim();
    if (resolved.startsWith('/')) {
      final base = AppConstants.baseUrl.replaceAll('/api', '');
      resolved = '$base$resolved';
    } else if (!resolved.startsWith('http://') && !resolved.startsWith('https://')) {
      final base = AppConstants.baseUrl.replaceAll('/api', '');
      resolved = '$base/$resolved';
    }

    final targetUrl = await getSignedFileUrl(resolved);
    final uri = Uri.tryParse(targetUrl);
    if (uri == null) return false;

    return await launchUrl(uri, mode: mode);
  }

  // Uploads a CSV/Excel roster for parsing only (no users are created yet) so
  // the caller can preview the rows and choose which ones to actually import
  // via bulk-create. Shares the same flexible header-matching logic as the
  // web app, since both call this same backend endpoint.
  Future<List<Map<String, String>>> parseStudentsCsv(List<int> bytes, String filename) async {
    final uri = Uri.parse('${AppConstants.baseUrl}/students/parse-csv');
    final request = http.MultipartRequest('POST', uri);
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode != 200) {
      throw Exception('Parse failed: ${response.statusCode} ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rows = (data['rows'] as List).cast<Map<String, dynamic>>();
    return rows.map((r) => r.map((k, v) => MapEntry(k, v?.toString() ?? ''))).toList();
  }

  // Uploads a CSV/Excel roster to the admin bulk-import endpoint, which parses
  // headers flexibly (accepts either a full-name column or first/last-name
  // columns) and creates one user per valid row.
  // The server imports `limit` rows per call and returns `next_offset` (null when finished),
  // so the caller loops. A rejected file (wrong template, too many rows…) throws with the
  // server's own explanation so it can be shown to the admin.
  Future<Map<String, dynamic>> bulkImportUsers(
    String role,
    List<int> bytes,
    String filename, {
    int offset = 0,
    int limit = 10,
    String? targetGrade,
    String? targetSection,
  }) async {
    Future<http.Response> sendOnce() async {
      final uri = Uri.parse('${AppConstants.baseUrl}/admin/bulk-import');
      final request = http.MultipartRequest('POST', uri);
      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.fields['role'] = role;
      request.fields['offset'] = '$offset';
      request.fields['limit'] = '$limit';
      if (targetGrade != null && targetSection != null && targetGrade.isNotEmpty && targetSection.isNotEmpty) {
        request.fields['target_grade'] = targetGrade;
        request.fields['target_section'] = targetSection;
        request.fields['target_class'] = '$targetGrade-$targetSection';
      }
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
      final streamedResponse = await request.send();
      return await http.Response.fromStream(streamedResponse);
    }

    var response = await sendOnce();
    if (response.statusCode == 401 && await _tryRefresh()) {
      response = await sendOnce();
    }
    if (response.statusCode != 200) {
      String detail = 'Import failed (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        detail = (decoded['detail'] ?? decoded['error'] ?? decoded['message'] ?? detail).toString();
      } catch (_) {}
      throw Exception(detail);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // Raw file download (e.g. the bulk-import template), authenticated like every other call.
  Future<List<int>> downloadBytes(String path) async {
    final response = await _withAuthRetry(() => http.get(Uri.parse('${AppConstants.baseUrl}$path'), headers: _headers()));
    if (response.statusCode != 200) {
      throw Exception('Download failed (${response.statusCode})');
    }
    return response.bodyBytes;
  }

  Future<http.Response> forgotPassword(String email) async {
    return await http.post(
      Uri.parse('${AppConstants.baseUrl}/auth/forgot-password'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'email': email}),
    );
  }
}
