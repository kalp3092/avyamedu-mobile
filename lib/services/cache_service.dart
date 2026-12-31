import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheEntry {
  final dynamic data;
  final String? etag;
  final int savedAt;

  const CacheEntry({
    required this.data,
    required this.savedAt,
    this.etag,
  });
}

/// Lightweight, high-performance offline cache service for EduCore.
/// Combines an in-memory cache for 0ms reads with SharedPreferences
/// persistence across app cold-starts, strictly scoped per (orgId, userId).
class CacheService {
  CacheService._();

  static const String _prefix = 'cache_';
  static const int _maxEntries = 150;
  static SharedPreferences? _prefs;
  static final Map<String, dynamic> _memoryCache = {};
  static final Map<String, int> _timestampCache = {};
  static final Map<String, String> _etagCache = {};

  static String? _currentUserId;
  static String? _currentOrgId;
  static String _scopePrefix = 'none_anon_';

  static String get currentScopePrefix => _scopePrefix;

  /// Sets the active tenant/user cache scope so sibling accounts on the same
  /// device never collide or leak cached payloads across account switches.
  static void setScope(String? userId, String? orgId) {
    final normOrg = (orgId != null && orgId.isNotEmpty) ? orgId : 'none';
    final normUser = (userId != null && userId.isNotEmpty) ? userId : 'anon';
    _currentOrgId = orgId;
    _currentUserId = userId;
    _scopePrefix = '${normOrg}_${normUser}_';
  }

  static void clearScope() {
    _currentOrgId = null;
    _currentUserId = null;
    _scopePrefix = 'none_anon_';
  }

  static String _scopedKey(String key) => '$_scopePrefix$key';

  static bool _isValidScopedKey(String cleanKey) {
    // Only preload/retain keys formatted with "<org>_<user>_..." or match safely
    return cleanKey.isNotEmpty;
  }

  /// Preload SharedPreferences instance and hot keys on app boot.
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    final keys = _prefs!.getKeys();
    for (final key in keys) {
      if (key.startsWith(_prefix)) {
        try {
          final raw = _prefs!.getString(key);
          if (raw != null) {
            final decoded = jsonDecode(raw);
            final scopedKey = key.substring(_prefix.length);
            if (!_isValidScopedKey(scopedKey)) continue;
            if (decoded is Map<String, dynamic> && decoded.containsKey('__data')) {
              _memoryCache[scopedKey] = decoded['__data'];
              _timestampCache[scopedKey] = (decoded['__saved_at'] as num?)?.toInt() ?? 0;
              final etag = decoded['__etag']?.toString();
              if (etag != null && etag.isNotEmpty) {
                _etagCache[scopedKey] = etag;
              }
            } else {
              _memoryCache[scopedKey] = decoded;
            }
          }
        } catch (_) {
          // Ignore corrupt entries
        }
      }
    }
  }

  /// Synchronously retrieve cached entry (data, etag, savedAt) in the active scope.
  /// Returns null if not cached or older than [maxAge].
  static CacheEntry? getEntry(String key, {Duration? maxAge}) {
    final scoped = _scopedKey(key);
    if (!_memoryCache.containsKey(scoped)) {
      final raw = _prefs?.getString('$_prefix$scoped');
      if (raw == null) return null;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> && decoded.containsKey('__data')) {
          _memoryCache[scoped] = decoded['__data'];
          _timestampCache[scoped] = (decoded['__saved_at'] as num?)?.toInt() ?? 0;
          final etag = decoded['__etag']?.toString();
          if (etag != null && etag.isNotEmpty) {
            _etagCache[scoped] = etag;
          }
        } else {
          _memoryCache[scoped] = decoded;
        }
      } catch (_) {
        return null;
      }
    }

    final savedAt = _timestampCache[scoped] ?? 0;
    if (maxAge != null && _timestampCache.containsKey(scoped)) {
      final age = DateTime.now().millisecondsSinceEpoch - savedAt;
      if (age > maxAge.inMilliseconds) {
        return null;
      }
    }

    return CacheEntry(
      data: _memoryCache[scoped],
      savedAt: savedAt,
      etag: _etagCache[scoped],
    );
  }

  /// Synchronously retrieve cached JSON object or list.
  /// Returns null if not cached or expired.
  static dynamic getJson(String key, {Duration? maxAge}) {
    return getEntry(key, maxAge: maxAge)?.data;
  }

  /// Store JSON data (and optional [etag]) in memory immediately and persist to disk.
  static Future<void> setJson(String key, dynamic data, {String? etag}) async {
    final scoped = _scopedKey(key);
    _memoryCache[scoped] = data;
    final now = DateTime.now().millisecondsSinceEpoch;
    _timestampCache[scoped] = now;
    if (etag != null && etag.isNotEmpty) {
      _etagCache[scoped] = etag;
    } else {
      _etagCache.remove(scoped);
    }

    _prefs ??= await SharedPreferences.getInstance();

    final payload = jsonEncode({
      '__saved_at': now,
      if (etag != null && etag.isNotEmpty) '__etag': etag,
      '__data': data,
    });
    await _prefs!.setString('$_prefix$scoped', payload);
    await _evictIfNeeded();
  }

  /// Refreshes the saved timestamp for [key] on 304 Not Modified without
  /// altering its cached payload or ETag.
  static Future<void> touch(String key) async {
    final scoped = _scopedKey(key);
    final entry = getEntry(key);
    if (entry == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    _timestampCache[scoped] = now;
    _prefs ??= await SharedPreferences.getInstance();

    final payload = jsonEncode({
      '__saved_at': now,
      if (entry.etag != null && entry.etag!.isNotEmpty) '__etag': entry.etag,
      '__data': entry.data,
    });
    await _prefs!.setString('$_prefix$scoped', payload);
  }

  static Future<void> _evictIfNeeded() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final cacheKeys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    if (cacheKeys.length <= _maxEntries) return;

    cacheKeys.sort((a, b) {
      final sa = a.substring(_prefix.length);
      final sb = b.substring(_prefix.length);
      final ta = _timestampCache[sa] ?? 0;
      final tb = _timestampCache[sb] ?? 0;
      return ta.compareTo(tb);
    });

    final toRemove = cacheKeys.length - _maxEntries;
    for (int i = 0; i < toRemove; i++) {
      final fullKey = cacheKeys[i];
      final scoped = fullKey.substring(_prefix.length);
      _memoryCache.remove(scoped);
      _timestampCache.remove(scoped);
      _etagCache.remove(scoped);
      await prefs.remove(fullKey);
    }
  }

  /// Remove a specific cached key in the active scope.
  static Future<void> remove(String key) async {
    final scoped = _scopedKey(key);
    _memoryCache.remove(scoped);
    _timestampCache.remove(scoped);
    _etagCache.remove(scoped);
    await _prefs?.remove('$_prefix$scoped');
  }

  /// Removes all cached entries in the active scope whose unscoped key matches
  /// [routePrefix] (exact match, subpath `/...`, or query `?`).
  static Future<void> removeByRoutePrefix(String routePrefix) async {
    bool matches(String unscoped) {
      return unscoped == routePrefix ||
          unscoped.startsWith('$routePrefix/') ||
          unscoped.startsWith('$routePrefix?');
    }

    final memKeysToRemove = <String>[];
    for (final scoped in _memoryCache.keys) {
      if (!scoped.startsWith(_scopePrefix)) continue;
      final unscoped = scoped.substring(_scopePrefix.length);
      if (matches(unscoped)) {
        memKeysToRemove.add(scoped);
      }
    }
    for (final scoped in memKeysToRemove) {
      _memoryCache.remove(scoped);
      _timestampCache.remove(scoped);
      _etagCache.remove(scoped);
    }

    final prefs = _prefs;
    if (prefs != null) {
      final fullPrefix = '$_prefix$_scopePrefix';
      final keysToRemove = <String>[];
      for (final fullKey in prefs.getKeys()) {
        if (!fullKey.startsWith(fullPrefix)) continue;
        final unscoped = fullKey.substring(fullPrefix.length);
        if (matches(unscoped)) {
          keysToRemove.add(fullKey);
        }
      }
      for (final fullKey in keysToRemove) {
        await prefs.remove(fullKey);
      }
    }
  }

  /// Clear all cached API payloads across all scopes (e.g. on user logout).
  static Future<void> clearAll() async {
    _memoryCache.clear();
    _timestampCache.clear();
    _etagCache.clear();
    clearScope();
    _prefs ??= await SharedPreferences.getInstance();
    final keys = _prefs!.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final key in keys) {
      await _prefs!.remove(key);
    }
  }

  static String? get currentUserId => _currentUserId;
  static String? get currentOrgId => _currentOrgId;
}
