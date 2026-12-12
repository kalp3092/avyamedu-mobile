import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/push_notification_service.dart';
import 'notification_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = false;
  List<dynamic> _notifications = [];
  bool _notificationsPermissionGranted = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _fetchNotifications();
  }

  Future<void> _checkPermissions() async {
    final granted = await PushNotificationService.instance.areNotificationsEnabled();
    if (mounted) {
      setState(() => _notificationsPermissionGranted = granted);
    }
  }

  Future<void> _requestOrOpenSettings() async {
    final granted = await PushNotificationService.instance.requestPermission();
    if (mounted) {
      setState(() => _notificationsPermissionGranted = granted);
    }
  }

  Future<void> _sendTestNotification() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Triggering test notification...'), duration: Duration(seconds: 1)),
      );
      await apiService.post('/notifications/test', {});
      await Future.delayed(const Duration(milliseconds: 600));
      _fetchNotifications();
    } catch (e) {
      print('Failed to send test notification: $e');
    }
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/notifications');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _notifications = data);
      }
    } catch (e) {
      print('Failed to load notifications: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _markRead(String id) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.patch('/notifications/$id/read', {});
      setState(() {
        final idx = _notifications.indexWhere((n) => n['id'] == id);
        if (idx != -1) _notifications[idx]['is_read'] = true;
      });
    } catch (e) {
      print('Failed to mark notification read: $e');
    }
  }

  Future<void> _markAllRead() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.post('/notifications/read-all', {});
      setState(() {
        for (var n in _notifications) {
          n['is_read'] = true;
        }
      });
    } catch (e) {
      print('Failed to mark all notifications read: $e');
    }
  }

  Future<void> _confirmDeleteAll() async {
    if (_notifications.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notificationsDeleteConfirmTitle),
        content: Text(l10n.notificationsDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.delete('/notifications');
      setState(() => _notifications = []);
    } catch (e) {
      print('Failed to delete all notifications: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).notificationsDeleteFailed), backgroundColor: AppConstants.error));
      }
    }
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    final d = DateTime.tryParse(isoString);
    if (d == null) return '';
    final local = d.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${_months[local.month - 1]} ${local.day}, ${local.year}, $hour12:$minute $period';
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'attendance':
        return Icons.calendar_today;
      case 'homework':
        return Icons.assignment;
      case 'leave':
        return Icons.event_busy;
      case 'result':
        return Icons.grade;
      case 'chat':
        return Icons.chat_bubble;
      case 'schedule':
        return Icons.event;
      case 'announcement':
        return Icons.campaign;
      case 'test':
        return Icons.quiz;
      case 'study_material':
        return Icons.menu_book;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(
          l10n.notificationsTitle,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _markAllRead,
            child: Text(
              l10n.notificationsMarkAllRead,
              style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined, color: AppConstants.primary),
            tooltip: 'Send Test Notification',
            onPressed: _isLoading ? null : _sendTestNotification,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppConstants.error),
            tooltip: l10n.notificationsDeleteAllTooltip,
            onPressed: _isLoading ? null : _confirmDeleteAll,
          ),
          const LanguageToggle(),
        ],
      ),
      body: Column(
        children: [
          if (!_notificationsPermissionGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppConstants.error.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.notifications_paused_rounded, color: AppConstants.error, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Notifications are off. Tap to enable phone alerts.',
                      style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppConstants.error),
                    ),
                  ),
                  TextButton(
                    onPressed: _requestOrOpenSettings,
                    child: const Text('Enable', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.error, fontSize: 12)),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                : _notifications.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.notifications_off_outlined, size: 44, color: AppConstants.outline),
                            const SizedBox(height: AppConstants.spaceSm),
                            Text(
                              l10n.notificationsAllCaughtUp,
                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                  onRefresh: _fetchNotifications,
                  color: AppConstants.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notif = _notifications[index];
                      final isRead = notif['is_read'] == true;

                      return Container(
                        margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                        decoration: BoxDecoration(
                          color: isRead ? AppConstants.surfaceContainerLowest : AppConstants.primary.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25)),
                        ),
                        child: ListTile(
                          onTap: () async {
                            if (!isRead) _markRead(notif['id'].toString());
                            final res = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => NotificationDetailScreen(notification: notif),
                              ),
                            );
                            if (res == 'deleted') {
                              setState(() {
                                _notifications.removeWhere((n) => n['id'] == notif['id']);
                              });
                            } else {
                              setState(() {
                                final idx = _notifications.indexWhere((n) => n['id'] == notif['id']);
                                if (idx != -1) _notifications[idx]['is_read'] = true;
                              });
                            }
                          },
                          contentPadding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd, vertical: 6.0),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppConstants.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(_iconForType(notif['type']?.toString()), color: AppConstants.primary, size: 18),
                          ),
                          title: Text(
                            notif['title']?.toString() ?? l10n.notificationsDefaultTitle,
                            style: GoogleFonts.inter(
                              textStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                                color: AppConstants.onSurface,
                              ),
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  notif['message']?.toString() ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    textStyle: const TextStyle(fontSize: 11, color: AppConstants.onSurfaceVariant, fontWeight: FontWeight.w500),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _formatDateTime(notif['created_at']?.toString()),
                                  style: GoogleFonts.inter(
                                    textStyle: const TextStyle(fontSize: 9.5, color: AppConstants.outline, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          trailing: !isRead
                              ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: AppConstants.error, shape: BoxShape.circle),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
    );
  }
}
