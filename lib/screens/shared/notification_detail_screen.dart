import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class NotificationDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? notification;

  const NotificationDetailScreen({Key? key, this.notification}) : super(key: key);

  @override
  State<NotificationDetailScreen> createState() => _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  Map<String, dynamic>? _notif;
  bool _markedRead = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _notif = widget.notification;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_notif == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        _notif = args;
      }
    }
    if (_notif != null && !_markedRead) {
      _markReadIfNeeded();
    }
  }

  Future<void> _markReadIfNeeded() async {
    final notif = _notif;
    if (notif == null) return;
    final isRead = notif['is_read'] == true;
    final id = notif['id']?.toString();
    if (!isRead && id != null && id.isNotEmpty) {
      _markedRead = true;
      final apiService = Provider.of<ApiService>(context, listen: false);
      try {
        await apiService.patch('/notifications/$id/read', {});
        if (mounted) {
          setState(() {
            _notif = Map<String, dynamic>.from(_notif!)..['is_read'] = true;
          });
        }
      } catch (e) {
        print('Error marking notification as read: $e');
      }
    }
  }

  Future<void> _confirmDelete() async {
    final notif = _notif;
    if (notif == null || _isDeleting) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notificationDeleteSingleConfirmTitle),
        content: Text(l10n.notificationDeleteSingleConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.commonDelete,
              style: const TextStyle(color: AppConstants.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final id = notif['id']?.toString();
    if (id == null || id.isEmpty) {
      Navigator.pop(context, 'deleted');
      return;
    }

    setState(() => _isDeleting = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.delete('/notifications/$id');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.notificationDeletedSuccess),
            backgroundColor: AppConstants.primary,
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pop(context, 'deleted');
      }
    } catch (e) {
      print('Failed to delete notification: $e');
      if (mounted) {
        setState(() => _isDeleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.notificationsDeleteFailed),
            backgroundColor: AppConstants.error,
          ),
        );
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
    return '${_months[local.month - 1]} ${local.day}, ${local.year} at $hour12:$minute $period';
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
        return Icons.notifications_rounded;
    }
  }

  Color _colorForType(String? type) {
    switch (type) {
      case 'attendance':
        return const Color(0xFF4F46E5); // Indigo
      case 'homework':
        return const Color(0xFF7C3AED); // Purple
      case 'leave':
        return const Color(0xFFEA580C); // Orange
      case 'result':
      case 'test':
        return const Color(0xFF059669); // Emerald
      case 'chat':
        return const Color(0xFF0284C7); // Sky
      case 'announcement':
        return const Color(0xFFD97706); // Amber
      default:
        return AppConstants.primary;
    }
  }

  String _labelForType(String? type) {
    switch (type) {
      case 'attendance':
        return 'Attendance';
      case 'homework':
        return 'Homework';
      case 'leave':
        return 'Leave Update';
      case 'result':
        return 'Exam Result';
      case 'test':
        return 'Class Test';
      case 'chat':
        return 'Message';
      case 'schedule':
        return 'Timetable';
      case 'announcement':
        return 'Announcement';
      case 'study_material':
        return 'Study Material';
      default:
        return 'General Alert';
    }
  }

  void _handleAction(BuildContext context, String? type, dynamic link, dynamic metadata) {
    final nav = Navigator.of(context);
    final linkStr = link?.toString() ?? '';
    final typeStr = type?.toString() ?? '';

    if (typeStr == 'chat' || linkStr.contains('chat')) {
      final convId = metadata is Map ? metadata['conversation_id']?.toString() : linkStr;
      if (convId != null && convId.isNotEmpty) {
        nav.pushNamed('/chat/conversation', arguments: {
          'conversation_id': convId,
          'other_user_name': metadata is Map ? metadata['sender_name']?.toString() ?? 'Chat' : 'Chat',
        });
        return;
      }
      nav.pushNamed('/chat/list');
      return;
    }

    if (typeStr == 'homework' || linkStr.contains('homework')) {
      nav.pushNamed('/student/homework');
      return;
    }

    if (typeStr == 'attendance' || linkStr.contains('attendance')) {
      nav.pushNamed('/student/attendance');
      return;
    }

    if (typeStr == 'result' || typeStr == 'test' || linkStr.contains('result')) {
      nav.pushNamed('/student/results');
      return;
    }

    if (typeStr == 'schedule' || linkStr.contains('schedule')) {
      nav.pushNamed('/student/schedule');
      return;
    }

    if (typeStr == 'leave' || linkStr.contains('leave')) {
      nav.pushNamed('/teacher/leave');
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notif = _notif;

    if (notif == null) {
      return Scaffold(
        backgroundColor: AppConstants.background,
        appBar: AppBar(
          backgroundColor: AppConstants.surfaceContainerLowest,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppConstants.onSurface),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            l10n.notificationDetailTitle,
            style: GoogleFonts.inter(
              textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        body: Center(
          child: Text(
            l10n.notificationsAllCaughtUp,
            style: GoogleFonts.inter(fontSize: 14, color: AppConstants.onSurfaceVariant),
          ),
        ),
      );
    }

    final type = notif['type']?.toString();
    final title = notif['title']?.toString() ?? l10n.notificationsDefaultTitle;
    final message = notif['message']?.toString() ?? '';
    final createdAt = _formatDateTime(notif['created_at']?.toString());
    final link = notif['link'];
    final metadata = notif['data'] ?? notif['metadata'];
    final themeColor = _colorForType(type);
    final typeLabel = _labelForType(type);

    final hasAction = type == 'chat' ||
        type == 'homework' ||
        type == 'attendance' ||
        type == 'result' ||
        type == 'test' ||
        type == 'schedule' ||
        type == 'leave';

    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppConstants.onSurface),
          onPressed: () => Navigator.pop(context, 'read'),
        ),
        title: Text(
          l10n.notificationDetailTitle,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        actions: [
          IconButton(
            icon: _isDeleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.error),
                  )
                : const Icon(Icons.delete_outline_rounded, color: AppConstants.error),
            tooltip: l10n.notificationDeleteSingleConfirmTitle,
            onPressed: _isDeleting ? null : _confirmDelete,
          ),
          const LanguageToggle(),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Badge and Date Card
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: themeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_iconForType(type), size: 14, color: themeColor),
                            const SizedBox(width: 6),
                            Text(
                              typeLabel,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: themeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (createdAt.isNotEmpty)
                        Text(
                          createdAt,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppConstants.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppConstants.onSurface,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),

            // Message Body Card
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Message',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppConstants.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    message.isNotEmpty ? message : 'No additional message text.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppConstants.onSurface,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),

            if (hasAction) ...[
              const SizedBox(height: AppConstants.spaceLg),
              ElevatedButton.icon(
                onPressed: () => _handleAction(context, type, link, metadata),
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  '${l10n.notificationActionOpen} $typeLabel',
                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ],

            const SizedBox(height: AppConstants.spaceMd),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, 'read'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(
                'Back to Notifications',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
