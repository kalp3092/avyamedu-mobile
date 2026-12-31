import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';
import '../utils/notification_l10n.dart';
import 'api_service.dart';

// Top-level background isolate handler for FCM.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (message.notification == null && message.data.isNotEmpty) {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('preferred_language') ?? 'en';
    final notifPayload = {
      'type': message.data['type'],
      'title': message.data['title'],
      'message': message.data['message'] ?? message.data['body'],
      'data': message.data,
    };
    final title = NotificationL10n.resolveTitle(notifPayload, lang);
    final body = NotificationL10n.resolveMessage(notifPayload, lang);
    if (title.isNotEmpty || body.isNotEmpty) {
      final localNotifications = FlutterLocalNotificationsPlugin();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await localNotifications.initialize(initSettings);
      await localNotifications.show(
        message.hashCode,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'educore_default',
            lang == 'gu' ? 'સામાન્ય સૂચનાઓ' : 'General Notifications',
            channelDescription: lang == 'gu'
                ? 'ચેટ સંદેશા, સમયપત્રક ફેરફારો અને અન્ય ચેતવણીઓ.'
                : 'Chat messages, schedule changes, and other alerts.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  }
}

class PushNotificationService with WidgetsBindingObserver {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static AndroidNotificationChannel _channelForLang(String lang) => AndroidNotificationChannel(
        'educore_default',
        lang == 'gu' ? 'સામાન્ય સૂચનાઓ' : 'General Notifications',
        description: lang == 'gu'
            ? 'ચેટ સંદેશા, સમયપત્રક ફેરફારો અને અન્ય ચેતવણીઓ.'
            : 'Chat messages, schedule changes, and other alerts.',
        importance: Importance.max, // High/Max importance for Heads-Up / Pop-up display
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

  bool _initialized = false;
  bool _tokenRefreshListenerAttached = false;
  Map<String, dynamic>? _pendingTapData;

  // In-app hovering notification state
  OverlayEntry? _hoveringOverlay;
  Timer? _hoveringTimer;

  // In-app real-time sync poller
  Timer? _syncTimer;
  ApiService? _syncApiService;
  bool _lifecycleObserverAttached = false;
  String? _lastNotifId;
  final Set<String> _alertedNotifIds = {};

  @visibleForTesting
  bool get hasActiveSyncTimer => _syncTimer?.isActive ?? false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (e) {
      print('Firebase init error: $e');
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        try {
          _handleTapData(Map<String, dynamic>.from(jsonDecode(payload)));
        } catch (e) {
          print('Failed to parse notification tap payload: $e');
        }
      },
    );

    // Create the max-importance notification channel on Android
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('preferred_language') ?? 'en';
    final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.createNotificationChannel(_channelForLang(lang));

    // Foreground listener for FCM messages
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _handleTapData(m.data));

    try {
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _pendingTapData = initialMessage.data;
      }
    } catch (e) {
      print('Failed to get initial FCM message: $e');
    }
  }

  /// Explicitly requests Android 13+ & iOS notification permission while the Activity is active.
  Future<bool> requestPermission() async {
    try {
      final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImplementation?.requestNotificationsPermission();

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      return granted ?? true;
    } catch (e) {
      print('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Checks if notifications are currently permitted on this device.
  Future<bool> areNotificationsEnabled() async {
    try {
      final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImplementation?.areNotificationsEnabled();
      return enabled ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Starts real-time in-app notification polling (120s fallback alongside FCM).
  /// Cancels the timer when backgrounded (`paused`/`inactive`/`detached`) and
  /// restarts it on `resumed`. Treats `lifecycleState == null` (cold start or
  /// widget tests) as active.
  void startInAppSync(ApiService apiService) {
    _syncApiService = apiService;
    if (!_lifecycleObserverAttached) {
      WidgetsBinding.instance.addObserver(this);
      _lifecycleObserverAttached = true;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      _scheduleSyncTimer();
    } else {
      _syncTimer?.cancel();
      _syncTimer = null;
    }
  }

  void _scheduleSyncTimer() {
    _syncTimer?.cancel();
    final api = _syncApiService;
    if (api == null) return;
    _syncTimer = Timer.periodic(const Duration(seconds: 120), (_) async {
      await pollNotificationsOnce(api);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _syncTimer?.cancel();
      _syncTimer = null;
    } else if (state == AppLifecycleState.resumed && _syncApiService != null) {
      _scheduleSyncTimer();
    }
  }

  @visibleForTesting
  Future<void> pollNotificationsOnce(ApiService apiService) async {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lang = prefs.getString('preferred_language') ?? 'en';
      final res = await apiService.get('/notifications', params: {'lang': lang, 'limit': '5'});
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        if (list.isNotEmpty) {
          final newest = Map<String, dynamic>.from(list.first as Map);
          final id = newest['id']?.toString() ?? '';
          final isRead = newest['is_read'] == true;

          if (_lastNotifId == null) {
            _lastNotifId = id;
            _alertedNotifIds.add(id);
            return;
          }

          if (_lastNotifId != id && !_alertedNotifIds.contains(id) && !isRead) {
            _lastNotifId = id;
            _alertedNotifIds.add(id);

            final title = NotificationL10n.resolveTitle(newest, lang);
            final body = NotificationL10n.resolveMessage(newest, lang);

            // 1. Show Phone Local Notification (Sound, Vibration & Heads-up)
            await showLocalNotification(
              id: newest.hashCode,
              title: title,
              body: body,
              payload: jsonEncode(newest),
            );

            // 2. Show In-App Hovering Notification Banner for 3 seconds
            showHoveringNotification(
              title: title,
              body: body,
              data: newest,
            );
          }
        }
      }
    } catch (_) {}
  }

  void stopInAppSync() {
    _syncApiService = null;
    _syncTimer?.cancel();
    _syncTimer = null;
    _lastNotifId = null;
    if (_lifecycleObserverAttached) {
      WidgetsBinding.instance.removeObserver(this);
      _lifecycleObserverAttached = false;
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('preferred_language') ?? 'en';
    final notification = message.notification;
    final rawMap = <String, dynamic>{
      'type': message.data['type'],
      'title': notification?.title ?? message.data['title'],
      'message': notification?.body ?? message.data['body'] ?? message.data['message'],
      'data': message.data,
    };
    final title = NotificationL10n.resolveTitle(rawMap, lang);
    final body = NotificationL10n.resolveMessage(rawMap, lang);
    final id = message.data['id']?.toString() ?? '';

    if (id.isNotEmpty) _alertedNotifIds.add(id);
    if (title.isEmpty && body.isEmpty) return;

    // 1. Phone system notification
    await showLocalNotification(
      id: message.hashCode,
      title: title,
      body: body,
      payload: jsonEncode(message.data),
    );

    // 2. In-app hovering notification banner for 3 seconds!
    showHoveringNotification(
      title: title,
      body: body,
      data: message.data,
    );
  }

  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lang = prefs.getString('preferred_language') ?? 'en';
      await _localNotifications.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'educore_default',
            lang == 'gu' ? 'સામાન્ય સૂચનાઓ' : 'General Notifications',
            channelDescription: lang == 'gu'
                ? 'ચેટ સંદેશા, સમયપત્રક ફેરફારો અને અન્ય ચેતવણીઓ.'
                : 'Chat messages, schedule changes, and other alerts.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      print('Failed to show local notification: $e');
    }
  }

  /// Displays a floating hovering notification banner at the top of the app for 3 seconds.
  void showHoveringNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) {
    dismissHoveringNotification();

    final overlayState = navigatorKey.currentState?.overlay;
    if (overlayState == null) return;

    final type = data?['type']?.toString();
    final iconData = _iconForType(type);
    final accentColor = _colorForType(type);

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        final topPad = MediaQuery.of(context).padding.top;

        return Positioned(
          top: topPad + 8,
          left: 12,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: Dismissible(
              key: UniqueKey(),
              direction: DismissDirection.up,
              onDismissed: (_) => dismissHoveringNotification(),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (context, val, child) {
                  return Opacity(
                    opacity: val.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -20 * (1 - val)),
                      child: child,
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      dismissHoveringNotification();
                      _handleTapData(data ?? {'title': title, 'message': body});
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(iconData, color: accentColor, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppConstants.onSurface,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context).notificationJustNow,
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    body,
                                    maxLines: type == 'complaint' ? 6 : 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppConstants.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: dismissHoveringNotification,
                            child: const Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(Icons.close_rounded, size: 18, color: AppConstants.outline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _hoveringOverlay = entry;
    overlayState.insert(entry);

    // Auto-dismiss after exactly 3 seconds
    _hoveringTimer = Timer(const Duration(seconds: 3), () {
      dismissHoveringNotification();
    });
  }

  /// Closes the hovering notification banner if currently shown.
  void dismissHoveringNotification() {
    _hoveringTimer?.cancel();
    _hoveringTimer = null;
    try {
      _hoveringOverlay?.remove();
    } catch (_) {}
    _hoveringOverlay = null;
  }

  // Called once from the app root after the first frame.
  void consumePendingTap() {
    final data = _pendingTapData;
    if (data == null) return;
    _pendingTapData = null;
    _handleTapData(data);
  }

  void _handleTapData(Map<String, dynamic> data) {
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    final ctx = navigatorKey.currentContext;
    final lang = ctx != null ? Localizations.localeOf(ctx).languageCode : 'en';
    final l10n = ctx != null ? AppLocalizations.of(ctx) : null;
    final type = data['type']?.toString();
    if (type == 'chat') {
      nav.pushNamed('/chat/conversation', arguments: {
        'conversation_id': data['conversation_id']?.toString() ?? '',
        'other_user_name': data['sender_name']?.toString() ?? (l10n?.navChat ?? 'Chat'),
      });
      return;
    }

    // Open Notification Details screen with a back button
    nav.pushNamed('/notifications/detail', arguments: {
      'id': data['id'] ?? data['notification_id'] ?? '',
      'type': type ?? 'general',
      'title': NotificationL10n.resolveTitle(data, lang),
      'message': NotificationL10n.resolveMessage(data, lang),
      'link': data['link'],
      'data': data['data'] ?? data['metadata'] ?? data,
      'created_at': data['created_at'] ?? DateTime.now().toIso8601String(),
    });
  }

  Future<String> _resolveActiveUserId(SharedPreferences prefs, String? explicitUserId) async {
    if (explicitUserId != null && explicitUserId.isNotEmpty) {
      return explicitUserId;
    }
    final raw = prefs.getString('user_profile');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['id'] != null && decoded['id'].toString().isNotEmpty) {
          return decoded['id'].toString();
        }
      } catch (_) {}
    }
    return 'anon';
  }

  static const String _lastFcmTokenKey = 'last_fcm_token';
  static const String _lastFcmTokenUserIdKey = 'last_fcm_token_user_id';

  /// Clears the cached device-level FCM registration so the next login
  /// re-registers the token cleanly.
  Future<void> clearRegisteredTokenCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastFcmTokenKey);
    await prefs.remove(_lastFcmTokenUserIdKey);
  }

  /// Registers [token] for [userId] (or active user) only if this device's
  /// active backend owner is not already `(userId, token)`.
  /// Tracking at the device level (rather than per-user) ensures switching
  /// `u1 -> u2 -> u1` re-registers `u1` after `u2` cleared `u1.fcm_token` on
  /// the server.
  @visibleForTesting
  Future<bool> syncDeviceToken(ApiService apiService, String token, {String? userId}) async {
    if (token.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final effectiveUserId = await _resolveActiveUserId(prefs, userId);
    if (prefs.getString(_lastFcmTokenKey) == token &&
        prefs.getString(_lastFcmTokenUserIdKey) == effectiveUserId) {
      return false;
    }
    final res = await apiService.post('/notifications/device-token', {'token': token});
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await prefs.setString(_lastFcmTokenKey, token);
      await prefs.setString(_lastFcmTokenUserIdKey, effectiveUserId);
      return true;
    }
    return false;
  }

  // Registers (or refreshes) this device's FCM token against whichever user is logged in.
  Future<void> registerToken(ApiService apiService, {String? userId}) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await syncDeviceToken(apiService, token, userId: userId);
      }
    } catch (e) {
      print('Failed to register push token: $e');
    }

    if (!_tokenRefreshListenerAttached) {
      _tokenRefreshListenerAttached = true;
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        try {
          await syncDeviceToken(apiService, newToken);
        } catch (e) {
          print('Failed to push refreshed token: $e');
        }
      });
    }
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'attendance':
        return Icons.calendar_today_rounded;
      case 'homework':
        return Icons.assignment_rounded;
      case 'leave':
        return Icons.event_busy_rounded;
      case 'result':
        return Icons.grade_rounded;
      case 'chat':
        return Icons.chat_bubble_rounded;
      case 'schedule':
        return Icons.event_rounded;
      case 'announcement':
        return Icons.campaign_rounded;
      case 'test':
        return Icons.quiz_rounded;
      case 'study_material':
        return Icons.menu_book_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Color _colorForType(String? type) {
    switch (type) {
      case 'attendance':
        return const Color(0xFF4F46E5);
      case 'homework':
        return const Color(0xFF7C3AED);
      case 'leave':
        return const Color(0xFFEA580C);
      case 'result':
      case 'test':
        return const Color(0xFF059669);
      case 'chat':
        return const Color(0xFF0284C7);
      case 'announcement':
        return const Color(0xFFD97706);
      default:
        return AppConstants.primary;
    }
  }
}
