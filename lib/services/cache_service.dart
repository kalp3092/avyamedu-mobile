import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight, high-performance offline cache service for EduCore.
/// Combines an in-memory cache for 0ms reads with SharedPreferences
/// persistence across app cold-starts.
class CacheService {
  CacheService._();

  static const String _prefix = 'cache_';
  static SharedPreferences? _prefs;
  static final Map<String, dynamic> _memoryCache = {};
  static final Map<String, int> _timestampCache = {};

  /// Preload SharedPreferences instance and hot keys on app boot.
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    // Warm up memory cache from SharedPreferences keys
    final keys = _prefs!.getKeys();
    for (final key in keys) {
      if (key.startsWith(_prefix)) {
        try {
          final raw = _prefs!.getString(key);
          if (raw != null) {
            final decoded = jsonDecode(raw);
            final cleanKey = key.substring(_prefix.length);
            if (decoded is Map<String, dynamic> && decoded.containsKey('__data')) {
              _memoryCache[cleanKey] = decoded['__data'];
              _timestampCache[cleanKey] = (decoded['__saved_at'] as num?)?.toInt() ?? 0;
            } else {
              _memoryCache[cleanKey] = decoded;
            }
          }
        } catch (_) {
          // Ignore corrupt entries
        }
      }
    }
  }

  /// Synchronously retrieve cached JSON object or list.
  /// Returns null if not cached or expired.
  static dynamic getJson(String key, {Duration? maxAge}) {
    if (!_memoryCache.containsKey(key)) {
      final raw = _prefs?.getString('$_prefix$key');
      if (raw == null) return null;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> && decoded.containsKey('__data')) {
          _memoryCache[key] = decoded['__data'];
          _timestampCache[key] = (decoded['__saved_at'] as num?)?.toInt() ?? 0;
        } else {
          _memoryCache[key] = decoded;
        }
      } catch (_) {
        return null;
      }
    }

    if (maxAge != null && _timestampCache.containsKey(key)) {
      final savedAt = _timestampCache[key] ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - savedAt;
      if (age > maxAge.inMilliseconds) {
        return null;
      }
    }

    return _memoryCache[key];
  }

  /// Store JSON data in memory immediately and persist to disk asynchronously.
  static Future<void> setJson(String key, dynamic data) async {
    _memoryCache[key] = data;
    final now = DateTime.now().millisecondsSinceEpoch;
    _timestampCache[key] = now;

    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }

    final payload = jsonEncode({
      '__saved_at': now,
      '__data': data,
    });
    await _prefs!.setString('$_prefix$key', payload);
  }

  /// Remove a specific cached key.
  static Future<void> remove(String key) async {
    _memoryCache.remove(key);
    _timestampCache.remove(key);
    await _prefs?.remove('$_prefix$key');
  }

  /// Clear all cached API payloads (e.g. on user logout).
  static Future<void> clearAll() async {
    _memoryCache.clear();
    _timestampCache.clear();
    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
    final keys = _prefs!.getKeys();
    for (final key in keys) {
      if (key.startsWith(_prefix)) {
        await _prefs!.remove(key);
      }
    }
  }
}
