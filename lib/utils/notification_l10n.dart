import 'package:intl/intl.dart';
import '../constants/complaint_data.dart';
import '../l10n/generated/app_localizations.dart';

class NotificationL10n {
  static const List<String> _enShortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> _guShortMonths = [
    'જાન્યુ', 'ફેબ્રુ', 'માર્ચ', 'એપ્રિલ', 'મે', 'જૂન',
    'જુલાઈ', 'ઓગસ્ટ', 'સપ્ટે', 'ઓક્ટો', 'નવે', 'ડિસે',
  ];

  static Map<String, dynamic> _extractData(Map<dynamic, dynamic> notif) {
    final raw = notif['data'] ?? notif['metadata'];
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const {};
  }

  static String _statusToGu(String status) {
    switch (status.trim().toLowerCase()) {
      case 'present':
        return 'હાજર';
      case 'absent':
        return 'ગેરહાજર';
      case 'late':
        return 'મોડું';
      case 'approved':
        return 'મંજૂર';
      case 'rejected':
        return 'નામંજૂર';
      case 'pending':
        return 'બાકી';
      default:
        return status;
    }
  }

  static String _statusToEn(String status) {
    switch (status.trim()) {
      case 'હાજર':
        return 'Present';
      case 'ગેરહાજર':
        return 'Absent';
      case 'મોડું':
        return 'Late';
      case 'મંજૂર':
        return 'Approved';
      case 'નામંજૂર':
        return 'Rejected';
      case 'બાકી':
        return 'Pending';
      default:
        return status;
    }
  }

  static String formatComplaintLines(String rawText, String langCode) {
    if (rawText.trim().isEmpty) return '';
    final lines = rawText.split('\n');
    return lines.map((line) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) return '';
      if (trimmed.startsWith('Custom: ')) {
        final content = trimmed.substring('Custom: '.length);
        return langCode == 'gu' ? 'શિક્ષકની નોંધ: $content' : 'Teacher Note: $content';
      }
      if (trimmed.startsWith('શિક્ષકની નોંધ: ')) {
        final content = trimmed.substring('શિક્ષકની નોંધ: '.length);
        return langCode == 'gu' ? trimmed : 'Teacher Note: $content';
      }
      // Also support comma-separated legacy strings
      if (trimmed.contains(', ') && !trimmed.contains(' (')) {
        final parts = trimmed.split(', ');
        return parts.map((p) => ComplaintData.formatForDisplay(p.trim(), langCode)).join(', ');
      }
      return ComplaintData.formatForDisplay(trimmed, langCode);
    }).where((s) => s.isNotEmpty).join('\n');
  }

  static String resolveTitle(Map<dynamic, dynamic> notif, String langCode) {
    final isGu = langCode == 'gu';
    final data = _extractData(notif);
    final type = notif['type']?.toString() ?? '';

    final explicit = isGu ? data['title_gu']?.toString() : data['title_en']?.toString();
    if (explicit != null && explicit.trim().isNotEmpty) {
      return explicit.trim();
    }

    final i18nKey = data['i18n_key']?.toString();
    final params = data['i18n_params'] is Map ? Map<String, dynamic>.from(data['i18n_params'] as Map) : const <String, dynamic>{};
    if (i18nKey != null && i18nKey.isNotEmpty) {
      final resolved = _titleFromKey(i18nKey, params, langCode);
      if (resolved != null) return resolved;
    }

    final rawTitle = notif['title']?.toString() ?? '';
    if (rawTitle.isEmpty) {
      return isGu ? 'સૂચના' : 'Notification';
    }

    if (isGu) {
      return _translateTitleEnToGu(rawTitle, type);
    } else {
      return _translateTitleGuToEn(rawTitle, type);
    }
  }

  static String resolveMessage(Map<dynamic, dynamic> notif, String langCode) {
    final isGu = langCode == 'gu';
    final data = _extractData(notif);
    final type = notif['type']?.toString() ?? '';

    // For complaint / teacher remark notifications, always prefer the full
    // untruncated complaint_text in metadata if available so legacy truncated
    // message fields never hide remarks.
    final fullComplaintText = data['complaint_text']?.toString() ?? '';

    final explicit = isGu ? data['message_gu']?.toString() : data['message_en']?.toString();
    if (explicit != null && explicit.trim().isNotEmpty) {
      if (type == 'complaint' && fullComplaintText.isNotEmpty) {
        final subject = data['subject']?.toString() ?? (data['i18n_params'] is Map ? (data['i18n_params']['subject']?.toString() ?? '') : '');
        final formattedBody = formatComplaintLines(fullComplaintText, langCode);
        if (subject.isNotEmpty && !explicit.contains(formattedBody)) {
          return isGu
              ? '$subject માટે શિક્ષકની નોંધ ઉમેરવામાં આવી છે: $formattedBody'
              : 'A teacher remark was recorded for $subject: $formattedBody';
        }
      }
      return explicit.trim();
    }

    final i18nKey = data['i18n_key']?.toString();
    final params = data['i18n_params'] is Map ? Map<String, dynamic>.from(data['i18n_params'] as Map) : const <String, dynamic>{};
    if (i18nKey != null && i18nKey.isNotEmpty) {
      final resolved = _messageFromKey(i18nKey, params, data, langCode);
      if (resolved != null) return resolved;
    }

    final rawMsg = (notif['message'] ?? notif['body'] ?? '').toString();
    if (type == 'complaint' && fullComplaintText.isNotEmpty) {
      final subject = data['subject']?.toString() ?? '';
      final formattedBody = formatComplaintLines(fullComplaintText, langCode);
      if (subject.isNotEmpty) {
        return isGu
            ? '$subject માટે શિક્ષકની નોંધ ઉમેરવામાં આવી છે: $formattedBody'
            : 'A teacher remark was recorded for $subject: $formattedBody';
      }
      return formattedBody;
    }

    if (rawMsg.isEmpty) return '';
    return isGu ? _translateMessageEnToGu(rawMsg) : _translateMessageGuToEn(rawMsg);
  }

  static String? _titleFromKey(String key, Map<String, dynamic> params, String langCode) {
    final isGu = langCode == 'gu';
    switch (key) {
      case 'attendance_updated':
        return isGu ? 'હાજરી અપડેટ થઈ' : 'Attendance Updated';
      case 'teacher_remark':
      case 'complaint':
        return isGu ? 'શિક્ષકની નોંધ / ફરિયાદ' : 'Teacher Remark / Complaint';
      case 'homework_new':
        final title = params['title']?.toString() ?? '';
        return isGu ? 'નવું ગૃહકાર્ય: $title' : 'New homework: $title';
      case 'result_new':
        final title = params['test_title']?.toString() ?? params['title']?.toString() ?? '';
        return isGu ? 'નવું પરિણામ: $title' : 'New result: $title';
      case 'leave_new':
        return isGu ? 'નવી રજા વિનંતી' : 'New leave request';
      case 'leave_approved':
        return isGu ? 'રજા મંજૂર' : 'Leave approved';
      case 'leave_rejected':
        return isGu ? 'રજા નામંજૂર' : 'Leave rejected';
      case 'schedule_updated':
        return isGu ? 'સમયપત્રક અપડેટ' : 'Schedule Updated';
      case 'study_material_new':
        final title = params['title']?.toString() ?? '';
        return isGu ? 'નવું અભ્યાસ સાહિત્ય: $title' : 'New study material: $title';
      case 'test_new':
        final title = params['title']?.toString() ?? '';
        return isGu ? 'નવી કસોટી: $title' : 'New test: $title';
      case 'test_notification':
        return isGu ? 'અવ્યમ એજ્યુ સૂચના' : 'Avyam Edu Notification';
      default:
        return null;
    }
  }

  static String? _messageFromKey(String key, Map<String, dynamic> params, Map<String, dynamic> data, String langCode) {
    final isGu = langCode == 'gu';
    switch (key) {
      case 'attendance_updated':
        final subject = params['subject']?.toString() ?? '';
        final date = params['date']?.toString() ?? '';
        final status = params['status']?.toString() ?? '';
        final statusText = isGu ? (params['status_gu']?.toString() ?? _statusToGu(status)) : (params['status_en']?.toString() ?? _statusToEn(status));
        return isGu
            ? 'તમારી $subject ની $date ના રોજની હાજરી $statusText તરીકે નોંધાઈ છે.'
            : 'Your attendance for $subject on $date has been marked $statusText.';
      case 'teacher_remark':
      case 'complaint':
        final subject = params['subject']?.toString() ?? data['subject']?.toString() ?? '';
        final rawText = (data['complaint_text'] ?? params['complaint_text'] ?? '').toString();
        final formatted = formatComplaintLines(rawText, langCode);
        return isGu
            ? '$subject માટે શિક્ષકની નોંધ ઉમેરવામાં આવી છે: $formatted'
            : 'A teacher remark was recorded for $subject: $formatted';
      case 'leave_approved':
        final start = params['start_date']?.toString() ?? '';
        final end = params['end_date']?.toString() ?? '';
        return isGu ? 'તમારી $start થી $end સુધીની રજા મંજૂર કરવામાં આવી છે.' : 'Your leave from $start to $end has been approved.';
      case 'leave_rejected':
        final start = params['start_date']?.toString() ?? '';
        final end = params['end_date']?.toString() ?? '';
        return isGu ? 'તમારી $start થી $end સુધીની રજા નામંજૂર કરવામાં આવી છે.' : 'Your leave from $start to $end has been rejected.';
      case 'chat_attachment':
        return isGu ? '📎 જોડાણ' : '📎 Attachment';
      case 'test_notification':
        return isGu
            ? 'પરીક્ષણ સૂચના: પોપઅપ ચેતવણી, અવાજ અને 3-સેકન્ડનું હોવરિંગ બેનર કાર્યરત છે!'
            : 'Test notification: popup alert, sound, and 3-second hovering banner are working!';
      default:
        return null;
    }
  }

  static String _translateTitleEnToGu(String title, String type) {
    final trimmed = title.trim();
    if (trimmed == 'Attendance Updated') return 'હાજરી અપડેટ થઈ';
    if (trimmed == 'Teacher Remark / Complaint') return 'શિક્ષકની નોંધ / ફરિયાદ';
    if (trimmed == 'New leave request') return 'નવી રજા વિનંતી';
    if (trimmed == 'Leave approved') return 'રજા મંજૂર';
    if (trimmed == 'Leave rejected') return 'રજા નામંજૂર';
    if (trimmed == 'Schedule Updated') return 'સમયપત્રક અપડેટ';
    if (trimmed == 'Notification') return 'સૂચના';
    if (trimmed == 'Avyam Edu Notification' || trimmed == 'Test Notification') return 'અવ્યમ એજ્યુ સૂચના';
    if (trimmed.startsWith('New homework: ')) {
      return 'નવું ગૃહકાર્ય: ${trimmed.substring('New homework: '.length)}';
    }
    if (trimmed.startsWith('New result: ')) {
      return 'નવું પરિણામ: ${trimmed.substring('New result: '.length)}';
    }
    if (trimmed.startsWith('New study material: ')) {
      return 'નવું અભ્યાસ સાહિત્ય: ${trimmed.substring('New study material: '.length)}';
    }
    if (trimmed.startsWith('New test: ')) {
      return 'નવી કસોટી: ${trimmed.substring('New test: '.length)}';
    }
    if (trimmed.startsWith('New announcement: ')) {
      return 'નવી જાહેરાત: ${trimmed.substring('New announcement: '.length)}';
    }
    return trimmed;
  }

  static String _translateTitleGuToEn(String title, String type) {
    final trimmed = title.trim();
    if (trimmed == 'હાજરી અપડેટ થઈ') return 'Attendance Updated';
    if (trimmed == 'શિક્ષકની નોંધ / ફરિયાદ') return 'Teacher Remark / Complaint';
    if (trimmed == 'નવી રજા વિનંતી') return 'New leave request';
    if (trimmed == 'રજા મંજૂર') return 'Leave approved';
    if (trimmed == 'રજા નામંજૂર') return 'Leave rejected';
    if (trimmed == 'સમયપત્રક અપડેટ') return 'Schedule Updated';
    if (trimmed == 'સૂચના') return 'Notification';
    if (trimmed == 'અવ્યમ એજ્યુ સૂચના') return 'Avyam Edu Notification';
    if (trimmed.startsWith('નવું ગૃહકાર્ય: ')) {
      return 'New homework: ${trimmed.substring('નવું ગૃહકાર્ય: '.length)}';
    }
    if (trimmed.startsWith('નવું પરિણામ: ')) {
      return 'New result: ${trimmed.substring('નવું પરિણામ: '.length)}';
    }
    if (trimmed.startsWith('નવું અભ્યાસ સાહિત્ય: ')) {
      return 'New study material: ${trimmed.substring('નવું અભ્યાસ સાહિત્ય: '.length)}';
    }
    if (trimmed.startsWith('નવી કસોટી: ')) {
      return 'New test: ${trimmed.substring('નવી કસોટી: '.length)}';
    }
    return trimmed;
  }

  static String _translateMessageEnToGu(String msg) {
    final trimmed = msg.trim();

    final attMatch = RegExp(r'^Your attendance for (.+?) on (.+?) has been marked (\w+)\.?$').firstMatch(trimmed);
    if (attMatch != null) {
      final subj = attMatch.group(1)!;
      final date = attMatch.group(2)!;
      final status = _statusToGu(attMatch.group(3)!);
      return 'તમારી $subj ની $date ના રોજની હાજરી $status તરીકે નોંધાઈ છે.';
    }

    final remarkMatch = RegExp(r'^A teacher remark was recorded for (.+?):\s*(.+)$', dotAll: true).firstMatch(trimmed);
    if (remarkMatch != null) {
      final subj = remarkMatch.group(1)!;
      final body = formatComplaintLines(remarkMatch.group(2)!, 'gu');
      return '$subj માટે શિક્ષકની નોંધ ઉમેરવામાં આવી છે: $body';
    }

    final hwDueMatch = RegExp(r'^Subject:\s*(.+?)\.\s*Due:\s*(.+)$').firstMatch(trimmed);
    if (hwDueMatch != null) {
      return 'વિષય: ${hwDueMatch.group(1)}. નિયત તારીખ: ${hwDueMatch.group(2)}';
    }

    final leaveDecMatch = RegExp(r'^Your leave from (.+?) to (.+?) has been (approved|rejected)\.?$', caseSensitive: false).firstMatch(trimmed);
    if (leaveDecMatch != null) {
      final start = leaveDecMatch.group(1)!;
      final end = leaveDecMatch.group(2)!;
      final st = _statusToGu(leaveDecMatch.group(3)!);
      return 'તમારી $start થી $end સુધીની રજા $st કરવામાં આવી છે.';
    }

    if (trimmed == '📎 Attachment') return '📎 જોડાણ';
    if (trimmed.contains('Test notification:') && trimmed.contains('hovering banner')) {
      return 'પરીક્ષણ સૂચના: પોપઅપ ચેતવણી, અવાજ અને 3-સેકન્ડનું હોવરિંગ બેનર કાર્યરત છે!';
    }

    return formatComplaintLines(trimmed, 'gu');
  }

  static String _translateMessageGuToEn(String msg) {
    final trimmed = msg.trim();

    final attMatch = RegExp(r'^તમારી (.+?) ની (.+?) ના રોજની હાજરી (\S+) તરીકે નોંધાઈ છે\.?$').firstMatch(trimmed);
    if (attMatch != null) {
      final subj = attMatch.group(1)!;
      final date = attMatch.group(2)!;
      final status = _statusToEn(attMatch.group(3)!);
      return 'Your attendance for $subj on $date has been marked $status.';
    }

    final remarkMatch = RegExp(r'^(.+?) માટે શિક્ષકની નોંધ ઉમેરવામાં આવી છે:\s*(.+)$', dotAll: true).firstMatch(trimmed);
    if (remarkMatch != null) {
      final subj = remarkMatch.group(1)!;
      final body = formatComplaintLines(remarkMatch.group(2)!, 'en');
      return 'A teacher remark was recorded for $subj: $body';
    }

    if (trimmed == '📎 જોડાણ') return '📎 Attachment';
    if (trimmed == 'પરીક્ષણ સૂચના: પોપઅપ ચેતવણી, અવાજ અને 3-સેકન્ડનું હોવરિંગ બેનર કાર્યરત છે!') {
      return 'Test notification: popup alert, sound, and 3-second hovering banner are working!';
    }

    return formatComplaintLines(trimmed, 'en');
  }

  static String resolveTypeLabel(String? type, AppLocalizations l10n) {
    switch (type) {
      case 'attendance':
        return l10n.notificationTypeAttendance;
      case 'homework':
        return l10n.notificationTypeHomework;
      case 'leave':
        return l10n.notificationTypeLeave;
      case 'result':
        return l10n.notificationTypeResult;
      case 'test':
        return l10n.notificationTypeTest;
      case 'chat':
        return l10n.notificationTypeChat;
      case 'schedule':
        return l10n.notificationTypeSchedule;
      case 'announcement':
        return l10n.notificationTypeAnnouncement;
      case 'study_material':
        return l10n.notificationTypeStudyMaterial;
      default:
        return l10n.notificationTypeGeneral;
    }
  }

  static String _guTimeOfDay(int hour) {
    if (hour >= 4 && hour < 12) return 'સવારે';
    if (hour >= 12 && hour < 16) return 'બપોરે';
    if (hour >= 16 && hour < 20) return 'સાંજે';
    return 'રાત્રે';
  }

  static String formatDateTime(String? isoString, String langCode, {bool includeAt = false}) {
    if (isoString == null || isoString.isEmpty) return '';
    final d = DateTime.tryParse(isoString);
    if (d == null) return '';
    final local = d.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');

    if (langCode == 'gu') {
      final monthLabel = _guShortMonths[local.month - 1];
      final period = _guTimeOfDay(local.hour);
      final datePart = '${local.day} $monthLabel ${local.year}';
      final timePart = '$period $hour12:$minute';
      return includeAt ? '$datePart, $timePart વાગ્યે' : '$datePart, $timePart';
    }

    try {
      final datePart = DateFormat.yMMMd('en').format(local);
      final period = local.hour >= 12 ? 'PM' : 'AM';
      return includeAt ? '$datePart at $hour12:$minute $period' : '$datePart, $hour12:$minute $period';
    } catch (_) {
      final monthLabel = _enShortMonths[local.month - 1];
      final period = local.hour >= 12 ? 'PM' : 'AM';
      final datePart = '$monthLabel ${local.day}, ${local.year}';
      return includeAt ? '$datePart at $hour12:$minute $period' : '$datePart, $hour12:$minute $period';
    }
  }

  static String formatAbsenceDateTime(String? dateStr, String? createdAtIso, String langCode) {
    final parsedCreated = (createdAtIso != null && createdAtIso.isNotEmpty) ? DateTime.tryParse(createdAtIso) : null;
    final parsedDate = (dateStr != null && dateStr.isNotEmpty) ? DateTime.tryParse(dateStr) : null;

    if (parsedCreated != null) {
      final local = parsedCreated.toLocal();
      final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
      final minute = local.minute.toString().padLeft(2, '0');
      final displayDate = parsedDate ?? local;
      if (langCode == 'gu') {
        final monthLabel = _guShortMonths[displayDate.month - 1];
        final period = _guTimeOfDay(local.hour);
        return '${displayDate.day} $monthLabel ${displayDate.year}, $period $hour12:$minute વાગ્યે';
      }
      final monthLabel = _enShortMonths[displayDate.month - 1];
      final period = local.hour >= 12 ? 'PM' : 'AM';
      return '$monthLabel ${displayDate.day}, ${displayDate.year} at $hour12:$minute $period';
    }

    if (parsedDate != null) {
      if (langCode == 'gu') {
        return '${parsedDate.day} ${_guShortMonths[parsedDate.month - 1]} ${parsedDate.year}';
      }
      return '${_enShortMonths[parsedDate.month - 1]} ${parsedDate.day}, ${parsedDate.year}';
    }

    return dateStr ?? '';
  }
}
