import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import 'api_service.dart';

// Top-level background isolate handler for FCM.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (message.notification == null && message.data.isNotEmpty) {
    final title = message.data['title']?.toString() ?? 'Notification';
    final body = message.data['body']?.toString() ?? message.data['message']?.toString() ?? '';
    if (title.isNotEmpty || body.isNotEmpty) {
      final localNotifications = FlutterLocalNotificationsPlugin();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await localNotifications.initialize(initSettings);
      await localNotifications.show(
        message.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'educore_default',
            'General Notifications',
            channelDescription: 'Chat messages, schedule changes, and other alerts.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  }
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'educore_default',
    'General Notifications',
    description: 'Chat messages, schedule changes, and other alerts.',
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
  String? _lastNotifId;
  final Set<String> _alertedNotifIds = {};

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
    final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.createNotificationChannel(_channel);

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

  /// Starts real-time in-app notification polling.
  /// When a new notification arrives in the database, it immediately triggers
  /// the 3-second hovering banner and mobile notification.
  void startInAppSync(ApiService apiService) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      try {
        final res = await apiService.get('/notifications');
        if (res.statusCode == 200) {
          final List list = jsonDecode(res.body);
          if (list.isNotEmpty) {
            final newest = list.first as Map;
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

              final title = newest['title']?.toString() ?? 'Notification';
              final body = newest['message']?.toString() ?? '';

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
                data: Map<String, dynamic>.from(newest),
              );
            }
          }
        }
      } catch (_) {}
    });
  }

  void stopInAppSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString() ?? 'Notification';
    final body = notification?.body ?? message.data['body']?.toString() ?? message.data['message']?.toString() ?? '';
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
      await _localNotifications.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'educore_default',
            'General Notifications',
            channelDescription: 'Chat messages, schedule changes, and other alerts.',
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
                                        'Now',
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
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppConstants.onSurfaceVariant,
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
    final type = data['type']?.toString();
    if (type == 'chat') {
      nav.pushNamed('/chat/conversation', arguments: {
        'conversation_id': data['conversation_id']?.toString() ?? '',
        'other_user_name': data['sender_name']?.toString() ?? 'Chat',
      });
      return;
    }

    // Open Notification Details screen with a back button
    nav.pushNamed('/notifications/detail', arguments: {
      'id': data['id'] ?? data['notification_id'] ?? '',
      'type': type ?? 'general',
      'title': data['title']?.toString() ?? 'Notification',
      'message': data['message']?.toString() ?? data['body']?.toString() ?? '',
      'link': data['link'],
      'data': data,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Registers (or refreshes) this device's FCM token against whichever user is logged in.
  Future<void> registerToken(ApiService apiService) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await apiService.post('/notifications/device-token', {'token': token});
      }
    } catch (e) {
      print('Failed to register push token: $e');
    }

    if (!_tokenRefreshListenerAttached) {
      _tokenRefreshListenerAttached = true;
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        try {
          await apiService.post('/notifications/device-token', {'token': newToken});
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
