import '../l10n/generated/app_localizations.dart';

String localizeLeaveStatus(AppLocalizations l10n, String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'approved':
      return l10n.leaveStatusApproved;
    case 'rejected':
      return l10n.leaveStatusRejected;
    case 'pending':
      return l10n.leaveStatusPending;
    default:
      return raw.isEmpty ? l10n.leaveStatusPending : raw;
  }
}

String localizeLeaveType(AppLocalizations l10n, String raw) {
  final key = raw.trim().toLowerCase().replaceAll('_', ' ');
  switch (key) {
    case '':
      return l10n.leaveTypeGeneral;
    case 'full day':
      return l10n.leaveTypeFullDay;
    case 'single day':
      return l10n.leaveTypeSingleDay;
    case 'multi day':
    case 'multiple days':
      return l10n.leaveTypeMultiDay;
    case 'half day':
      return l10n.leaveTypeHalfDay;
    case 'medical':
    case 'medical leave':
      return l10n.leaveTypeMedical;
    case 'sick':
    case 'sick leave':
      return l10n.teacherLeaveTypeSick;
    case 'casual':
    case 'casual leave':
      return l10n.teacherLeaveTypeCasual;
    case 'emergency':
    case 'emergency leave':
      return l10n.teacherLeaveTypeEmergency;
    case 'other':
      return l10n.teacherLeaveTypeOther;
    default:
      return raw;
  }
}
