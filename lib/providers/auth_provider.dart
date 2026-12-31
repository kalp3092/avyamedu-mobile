import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/push_notification_service.dart';
import '../services/cache_service.dart';
import '../widgets/launch_logo_overlay.dart';

const String _savedAccountsKey = 'saved_accounts';

// Keeps every screen's view of the cached profile (assigned_classes,
// subjects, etc.) fresh without each one having to remember to refetch
// itself — a single shared poll while logged in, plus an immediate refresh
// whenever the app comes back to the foreground so returning from being
// away doesn't wait out the poll interval.
class AuthProvider extends ChangeNotifier with WidgetsBindingObserver {
  final ApiService apiService;
  final PushNotificationService? pushService;
  UserProfile? _user;
  String _currentLanguage = 'en';
  bool _isLoading = false;
  String? _lastError;
  Timer? _pollTimer;
  Future<void>? _refreshProfileFuture;
  String? _refreshProfileUserId;
  DateTime? _lastProfileRefreshAt;
  static const Duration resumeRefreshCooldown = Duration(minutes: 2);
  List<Map<String, dynamic>> _pendingProfiles = [];
  List<Map<String, dynamic>> _linkedProfiles = [];

  AuthProvider(this.apiService, {this.pushService}) {
    WidgetsBinding.instance.addObserver(this);
  }

  UserProfile? get user => _user;
  String get currentLanguage => _currentLanguage;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  List<Map<String, dynamic>> get pendingProfiles => _pendingProfiles;
  List<Map<String, dynamic>> get linkedProfiles => _linkedProfiles;

  void clearPendingProfiles() {
    _pendingProfiles = [];
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_user == null) {
      if (state != AppLifecycleState.resumed) _stopPolling();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      final last = _lastProfileRefreshAt;
      if (last == null || DateTime.now().difference(last) >= resumeRefreshCooldown) {
        refreshProfile();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _stopPolling();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) {
      _pollTimer = null;
      return;
    }
    _pollTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      final current = WidgetsBinding.instance.lifecycleState;
      if (current == null || current == AppLifecycleState.resumed) {
        refreshProfile();
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> loadSession() async {
    _isLoading = true;
    notifyListeners();

    await apiService.init();
    final prefs = await SharedPreferences.getInstance();
    final savedUserJson = prefs.getString('user_profile');
    final savedToken = prefs.getString('access_token');

    if (savedUserJson != null && savedToken != null) {
      try {
        _user = UserProfile.fromJson(jsonDecode(savedUserJson));
        CacheService.setScope(_user?.id, _user?.orgId);
        _startPolling();
        pushService?.startInAppSync(apiService);
        // The cached copy could be arbitrarily stale (e.g. the app left
        // signed in for days) — reconcile it immediately without blocking
        // pre-runApp startup so /auth/me runs concurrently with LaunchLogoOverlay.
        unawaited(refreshProfile());
        unawaited(fetchLinkedProfiles());
      } catch (e) {
        print('Error parsing cached session user: $e');
        await logout();
      }
    }

    final savedLang = prefs.getString('preferred_language');
    if (savedLang != null) {
      _currentLanguage = savedLang;
    } else if (_user != null) {
      _currentLanguage = _user!.preferredLanguage;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String identifier, String password, {bool rememberMe = false, String? userId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final response = await apiService.login(identifier, password, rememberMe: rememberMe, userId: userId);
      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (body['requires_profile_selection'] == true) {
          final rawList = body['profiles'] as List?;
          _pendingProfiles = (rawList ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _isLoading = false;
          notifyListeners();
          return false;
        }

        final access = body['access']?.toString();
        final refresh = body['refresh']?.toString();
        final userData = body['user'] as Map<String, dynamic>?;

        if (access != null && userData != null) {
          _pendingProfiles = [];
          await apiService.setTokens(access: access, refresh: refresh);
          _user = UserProfile.fromJson(userData);
          CacheService.setScope(_user?.id, _user?.orgId);
          _lastProfileRefreshAt = DateTime.now();

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_profile', jsonEncode(userData));
          if (prefs.getString('preferred_language') == null && _user?.preferredLanguage != null) {
            _currentLanguage = _user!.preferredLanguage;
          }
          await _upsertSavedAccount(access: access, refresh: refresh, userJson: userData);
          pushService?.requestPermission();
          pushService?.registerToken(apiService, userId: _user?.id);
          pushService?.startInAppSync(apiService);
          _startPolling();
          fetchLinkedProfiles();

          _isLoading = false;
          notifyListeners();
          return true;
        }
      }
      _lastError = body['detail']?.toString() ?? 'Invalid email/phone or password.';
    } catch (e) {
      print('Login error: $e');
      _lastError = 'Could not reach the server. Please check your connection.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  // The cached profile from login never updates on its own, so a class or
  // subject reassigned to this teacher after their session started stays
  // invisible until they log out and back in. Called wherever that staleness
  // would actually be noticed (e.g. the attendance class filter).
  Future<void> refreshProfile() {
    final currentUser = _user;
    if (currentUser == null) return Future.value();
    final expectedUserId = currentUser.id;
    if (_refreshProfileFuture != null && _refreshProfileUserId == expectedUserId) {
      return _refreshProfileFuture!;
    }
    _refreshProfileUserId = expectedUserId;
    final future = _doRefreshProfile(expectedUserId);
    _refreshProfileFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshProfileFuture, future)) {
        _refreshProfileFuture = null;
        _refreshProfileUserId = null;
      }
    });
  }

  Future<void> _doRefreshProfile(String expectedUserId) async {
    if (_user == null || _user!.id != expectedUserId) return;
    _lastProfileRefreshAt = DateTime.now();
    try {
      final res = await apiService.get('/auth/me', timeout: const Duration(seconds: 4));
      if (_user == null || _user!.id != expectedUserId) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final currentJson = _user!.toJson();
        final nestedUser = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
        final nestedOrg = data['organization'] is Map ? Map<String, dynamic>.from(data['organization'] as Map) : null;
        final merged = <String, dynamic>{
          ...currentJson,
          if (nestedUser != null) ...nestedUser,
          ...data,
        };
        if (merged['org_name'] == null && nestedOrg != null && nestedOrg['name'] != null) {
          merged['org_name'] = nestedOrg['name'];
        }
        if (merged['org_logo_url'] == null && nestedOrg != null && nestedOrg['logo_url'] != null) {
          merged['org_logo_url'] = nestedOrg['logo_url'];
        }
        if ((merged['assigned_classes'] == null ||
                (merged['assigned_classes'] is List && (merged['assigned_classes'] as List).isEmpty)) &&
            currentJson['assigned_classes'] != null &&
            (currentJson['assigned_classes'] as List).isNotEmpty) {
          merged['assigned_classes'] = currentJson['assigned_classes'];
        }
        if ((merged['subjects'] == null ||
                (merged['subjects'] is List && (merged['subjects'] as List).isEmpty)) &&
            currentJson['subjects'] != null &&
            (currentJson['subjects'] as List).isNotEmpty) {
          merged['subjects'] = currentJson['subjects'];
        }
        final updatedUser = UserProfile.fromJson(merged);
        final updatedJson = updatedUser.toJson();
        _user = updatedUser;
        CacheService.setScope(_user?.id, _user?.orgId);
        final prefs = await SharedPreferences.getInstance();
        if (_user == null || _user!.id != expectedUserId) return;
        await prefs.setString('user_profile', jsonEncode(updatedJson));
        await _syncSavedAccountUser(updatedJson);
        _precacheOrgLogo(_user?.orgLogoUrl);
        notifyListeners();
      } else if (res.statusCode == 401) {
        // ApiService._withAuthRetry transparently attempted a token refresh on 401.
        // Only log out if the refresh token itself was definitively rejected (401/missing),
        // not when a network blip or transient 5xx prevented refreshing.
        if (apiService.lastRefreshWasDefinitiveAuthFailure) {
          await logout();
        }
      } else if (res.statusCode == 403) {
        // The organization was paused / suspended after this session started.
        try {
          final code = (jsonDecode(res.body) as Map<String, dynamic>)['code']?.toString();
          if (code == 'ORG_PAUSED' || code == 'ORG_SUSPENDED') {
            await logout();
          }
        } catch (_) {}
      }
    } catch (e) {
      print('Failed to refresh user profile: $e');
    }
  }

  Future<void> updateOrgInfo({String? orgName, String? orgLogoUrl, bool clearOrgLogo = false}) async {
    if (_user == null) return;
    final updatedJson = _user!.toJson();
    if (orgName != null) {
      updatedJson['org_name'] = orgName;
    }
    if (clearOrgLogo) {
      updatedJson['org_logo_url'] = null;
    } else if (orgLogoUrl != null) {
      updatedJson['org_logo_url'] = orgLogoUrl;
    }

    _user = UserProfile.fromJson(updatedJson);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile', jsonEncode(updatedJson));
    await _syncSavedAccountUser(updatedJson);
    if (orgLogoUrl != null && orgLogoUrl.isNotEmpty) {
      _precacheOrgLogo(orgLogoUrl);
    }
    notifyListeners();
  }

  void _precacheOrgLogo(String? url) {
    if (url == null || url.isEmpty) return;
    final key = LaunchLogoOverlay.logoCacheKey(url);
    if (CacheService.getJson(key) != null) return;
    http.get(Uri.parse(url)).timeout(const Duration(seconds: 5)).then((res) {
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        CacheService.setJson(key, base64Encode(res.bodyBytes));
      }
    }).catchError((_) {});
  }

  // Mirrors the web app's "Account Credentials" save behavior: there is no
  // backend profile-update endpoint, so this just updates the cached session
  // (matches SettingsPage.jsx's handleSaveProfile, which writes to localStorage only).
  Future<void> updateProfileLocal({required String firstName, required String lastName, required String phone}) async {
    if (_user == null) return;
    final updatedJson = _user!.toJson();
    updatedJson['first_name'] = firstName;
    updatedJson['last_name'] = lastName;
    updatedJson['full_name'] = '$firstName $lastName'.trim();
    updatedJson['phone'] = phone;

    _user = UserProfile.fromJson(updatedJson);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile', jsonEncode(updatedJson));
    await _syncSavedAccountUser(updatedJson);
    notifyListeners();
  }

  /// Updates account credentials (name, email, phone, and/or password) via
  /// PUT /auth/me/credentials. Returns null on success or a user-facing error
  /// message on failure (e.g. 400 wrong password / validation, 409 conflict).
  Future<String?> updateCredentials({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? newPassword,
  }) async {
    if (_user == null) {
      return _currentLanguage == 'gu' ? 'પ્રમાણિત નથી.' : 'Not authenticated.';
    }
    _lastError = null;

    final payload = <String, dynamic>{};
    if (firstName != null) payload['first_name'] = firstName.trim();
    if (lastName != null) payload['last_name'] = lastName.trim();
    if (email != null) payload['email'] = email.trim().toLowerCase();
    if (phone != null) payload['phone'] = phone.trim();
    if (currentPassword != null && currentPassword.isNotEmpty) {
      payload['current_password'] = currentPassword;
    }
    if (newPassword != null && newPassword.isNotEmpty) {
      payload['new_password'] = newPassword;
    }

    try {
      final res = await apiService.put('/auth/me/credentials', payload);
      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          data = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}

      if (res.statusCode == 200) {
        final access = (data['access'] ?? data['access_token'])?.toString();
        final refresh = (data['refresh'] ?? data['refresh_token'])?.toString();
        final nestedUser = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
        final currentJson = _user!.toJson();
        final merged = <String, dynamic>{
          ...currentJson,
          ...data,
          if (nestedUser != null) ...nestedUser,
        };
        merged.remove('access');
        merged.remove('refresh');
        merged.remove('access_token');
        merged.remove('refresh_token');
        merged.remove('detail');
        merged.remove('user');
        merged.remove('organization');

        if (access != null && access.isNotEmpty) {
          await apiService.setTokens(
            access: access,
            refresh: (refresh != null && refresh.isNotEmpty) ? refresh : apiService.refreshToken,
          );
        }

        _user = UserProfile.fromJson(merged);
        final updatedJson = _user!.toJson();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', jsonEncode(updatedJson));
        await _upsertSavedAccount(
          access: access ?? apiService.token ?? '',
          refresh: (refresh != null && refresh.isNotEmpty) ? refresh : apiService.refreshToken,
          userJson: updatedJson,
        );
        notifyListeners();
        unawaited(fetchLinkedProfiles());
        return null;
      }

      final detail = (data['detail'] ?? data['error'] ?? data['message'])?.toString();
      if (detail != null && detail.isNotEmpty) {
        _lastError = detail;
        return detail;
      }
      if (res.statusCode == 400) {
        _lastError = _currentLanguage == 'gu'
            ? 'અમાન્ય ઇનપુટ અથવા ખોટો વર્તમાન પાસવર્ડ.'
            : 'Invalid input or incorrect current password.';
        return _lastError;
      }
      if (res.statusCode == 409) {
        _lastError = _currentLanguage == 'gu'
            ? 'ઇમેઇલ અથવા ફોન નંબર પહેલેથી ઉપયોગમાં છે.'
            : 'Email or phone number is already in use.';
        return _lastError;
      }
      _lastError = _currentLanguage == 'gu'
          ? 'ઓળખપત્ર અપડેટ કરવામાં નિષ્ફળ (${res.statusCode}).'
          : 'Failed to update credentials (${res.statusCode}).';
      return _lastError;
    } catch (e) {
      print('Failed to update credentials: $e');
      _lastError = _currentLanguage == 'gu'
          ? 'સર્વર સુધી પહોંચી શકાયું નથી. કૃપા કરીને તમારું કનેક્શન તપાસો.'
          : 'Could not reach the server. Please check your connection.';
      return _lastError;
    }
  }

  // Persists the user's language choice on their account (mirrors the web
  // app's AuthContext.changeLanguage — PATCH /auth/me/language), so the
  // preference follows them across devices and resets to English on
  // logout/switching to an account without one, exactly like the web.
  Future<void> changeLanguage(String language) async {
    if (_currentLanguage == language) return;
    _currentLanguage = language;

    if (_user != null) {
      final updatedJson = _user!.toJson();
      updatedJson['preferred_language'] = language;
      _user = UserProfile.fromJson(updatedJson);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('preferred_language', language);
    if (_user != null) {
      final localJson = _user!.toJson();
      await prefs.setString('user_profile', jsonEncode(localJson));
      await _syncSavedAccountUser(localJson);
    }
    notifyListeners();

    if (_user != null) {
      try {
        final res = await apiService.patch('/auth/me/language', {'language': language});
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          _user = UserProfile.fromJson(data);
          final syncedJson = _user!.toJson();
          await prefs.setString('user_profile', jsonEncode(syncedJson));
          await _syncSavedAccountUser(syncedJson);
          notifyListeners();
        }
      } catch (e) {
        print('Failed to sync language preference to backend: $e');
      }
    }
  }

  Future<void> logout() async {
    _stopPolling();
    pushService?.stopInAppSync();
    await (pushService ?? PushNotificationService.instance).clearRegisteredTokenCache();
    _user = null;
    _linkedProfiles = [];
    _lastProfileRefreshAt = null;
    _refreshProfileFuture = null;
    _refreshProfileUserId = null;
    await apiService.setTokens(access: null, refresh: null);
    await CacheService.clearAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_profile');
    notifyListeners();
  }

  // ---- Multi-account "Switch Profile" support (mirrors the web app's saved-accounts feature) ----

  Future<List<Map<String, dynamic>>> _readSavedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedAccountsKey);
    if (raw == null) return [];
    try {
      final List decoded = jsonDecode(raw);
      return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      print('Failed to parse saved accounts: $e');
      return [];
    }
  }

  Future<void> _writeSavedAccounts(List<Map<String, dynamic>> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedAccountsKey, jsonEncode(accounts));
  }

  Future<void> _upsertSavedAccount({required String access, String? refresh, required Map<String, dynamic> userJson}) async {
    final accounts = await _readSavedAccounts();
    final userId = userJson['id']?.toString();
    accounts.removeWhere((a) => (a['user']?['id']?.toString()) == userId);
    accounts.add({'access': access, 'refresh': refresh, 'user': userJson});
    await _writeSavedAccounts(accounts);
  }

  Future<void> _syncSavedAccountUser(Map<String, dynamic> userJson) async {
    final userId = userJson['id']?.toString();
    if (userId == null || userId.isEmpty) return;
    final accounts = await _readSavedAccounts();
    final idx = accounts.indexWhere((a) => (a['user']?['id']?.toString()) == userId);
    if (idx == -1) return;
    final updated = Map<String, dynamic>.from(accounts[idx]);
    updated['user'] = userJson;
    if (apiService.token != null) {
      updated['access'] = apiService.token;
    }
    if (apiService.refreshToken != null) {
      updated['refresh'] = apiService.refreshToken;
    }
    accounts[idx] = updated;
    await _writeSavedAccounts(accounts);
  }

  // All remembered accounts except the one currently signed in. Validates
  // each against the backend first and drops any whose account no longer
  // exists (e.g. deleted by an admin) — otherwise the Switch Profile list
  // keeps showing dead accounts forever, since they're only ever cached
  // locally on this device.
  Future<List<Map<String, dynamic>>> savedAccountsExcludingCurrent() async {
    final accounts = await _validateAndPruneSavedAccounts();
    return accounts.where((a) => (a['user']?['id']?.toString()) != _user?.id).toList();
  }

  Future<List<Map<String, dynamic>>> _validateAndPruneSavedAccounts() async {
    final accounts = await _readSavedAccounts();
    if (accounts.isEmpty) return accounts;

    // Check every saved account's refresh token in parallel — /auth/token/refresh
    // now genuinely verifies the user still exists (401s otherwise), so a single
    // call per account is enough. A definitive 401 means the account is gone; any
    // other outcome (success, or a network hiccup) keeps it, so a brief connectivity
    // blip never wipes out a real saved profile.
    final results = await Future.wait(accounts.map((account) async {
      final refresh = account['refresh']?.toString();
      if (refresh == null) return null;
      final freshAccess = await _probeRefresh(refresh);
      if (freshAccess == 'invalid') return null;
      if (freshAccess != null) account['access'] = freshAccess;
      return account;
    }));

    final valid = results.whereType<Map<String, dynamic>>().toList();
    if (valid.length != accounts.length) {
      await _writeSavedAccounts(valid);
    }
    return valid;
  }

  // Returns the fresh access token on success, the literal string 'invalid'
  // on a definitive 401 (account deleted / token invalid), or null on any
  // other outcome (network error, timeout, unexpected response) — callers
  // treat null as "couldn't verify, don't touch it".
  Future<String?> _probeRefresh(String refreshToken) async {
    try {
      final res = await http
          .post(
            Uri.parse('${AppConstants.baseUrl}/auth/token/refresh'),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({'refresh': refreshToken}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['access']?.toString();
      }
      if (res.statusCode == 401) {
        return 'invalid';
      }
      return null;
    } catch (e) {
      print('Saved-account validation check failed: $e');
      return null;
    }
  }

  Future<void> fetchLinkedProfiles() async {
    if (_user == null) {
      _linkedProfiles = [];
      return;
    }
    try {
      final res = await apiService.get('/auth/linked-profiles');
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (body['profiles'] as List?) ?? [];
        _linkedProfiles = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        notifyListeners();
      }
    } catch (e) {
      print('Failed to fetch linked profiles: $e');
    }
  }

  Future<bool> switchRole(String targetUserId) async {
    try {
      final res = await apiService.post('/auth/switch-role', {'target_user_id': targetUserId});
      if (res.statusCode != 200) return false;

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final access = body['access']?.toString();
      final refresh = body['refresh']?.toString();
      final userData = body['user'] as Map<String, dynamic>?;
      if (access == null || userData == null) return false;

      await apiService.setTokens(access: access, refresh: refresh);
      _user = UserProfile.fromJson(userData);
      CacheService.setScope(_user?.id, _user?.orgId);
      _lastProfileRefreshAt = DateTime.now();
      _refreshProfileFuture = null;
      _refreshProfileUserId = null;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_profile', jsonEncode(userData));
      await _upsertSavedAccount(access: access, refresh: refresh, userJson: userData);
      pushService?.registerToken(apiService, userId: _user?.id);
      pushService?.startInAppSync(apiService);
      _startPolling();
      await fetchLinkedProfiles();
      notifyListeners();
      return true;
    } catch (e) {
      print('Failed to switch role: $e');
      return false;
    }
  }

  Future<bool> switchToAccount(String userId) async {
    final accounts = await _readSavedAccounts();
    final match = accounts.firstWhere(
      (a) => (a['user']?['id']?.toString()) == userId,
      orElse: () => {},
    );
    if (match.isEmpty) return false;

    final access = match['access']?.toString();
    final rawUser = match['user'];
    final userJson = rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;
    if (access == null || userJson == null) return false;

    await apiService.setTokens(access: access, refresh: match['refresh']?.toString());
    _user = UserProfile.fromJson(userJson);
    CacheService.setScope(_user?.id, _user?.orgId);
    _lastProfileRefreshAt = null;
    _refreshProfileFuture = null;
    _refreshProfileUserId = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile', jsonEncode(userJson));
    pushService?.registerToken(apiService, userId: _user?.id);
    pushService?.startInAppSync(apiService);
    _startPolling();

    notifyListeners();
    unawaited(refreshProfile());
    return true;
  }

  // Sign out of the current session but keep other remembered accounts,
  // so the user can log into a new one and switch back later.
  Future<void> logoutKeepingSavedAccounts() async {
    _stopPolling();
    pushService?.stopInAppSync();
    await (pushService ?? PushNotificationService.instance).clearRegisteredTokenCache();
    _user = null;
    _lastProfileRefreshAt = null;
    _refreshProfileFuture = null;
    _refreshProfileUserId = null;
    CacheService.clearScope();
    await apiService.setTokens(access: null, refresh: null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_profile');
    notifyListeners();
  }
}
