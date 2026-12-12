import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'app_bottom_nav.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/shared/settings_screen.dart';
import '../screens/admin/leave_approval_screen.dart';
import '../screens/admin/user_management_screen.dart';
import '../screens/admin/announcements_screen.dart';
import '../screens/teacher/attendance_screen.dart';
import '../screens/teacher/teacher_academics_hub_screen.dart';
import '../screens/teacher/teacher_manage_students_screen.dart';
import '../screens/student/student_academics_hub_screen.dart';
import '../screens/student/student_schedule_screen.dart';
import '../screens/superadmin/payments_screen.dart';
import '../screens/superadmin/applications_screen.dart';
import '../l10n/generated/app_localizations.dart';

// Semantic tab identifiers so screens don't need to know raw nav-bar indices,
// which differ per role and shift whenever a role's item list changes.
enum NavTab { home, academics, chat, account, students, schedule, users, announcements, applications, none }

// Single source of truth for each role's bottom nav bar, so it can be
// attached to every screen (not just dashboards) and always stays in sync.
class RoleBottomNav extends StatelessWidget {
  final NavTab active;

  const RoleBottomNav({Key? key, this.active = NavTab.none}) : super(key: key);

  // Tapping a tab always returns to a clean two-deep stack (dashboard + the
  // tapped destination) instead of piling screens on top of each other.
  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _switchTo(BuildContext context, Widget screen) {
    // pushAndRemoveUntil animates the transition from whatever screen is
    // currently on top (unlike popUntil+push, which pops instantly back to
    // the dashboard first and then animates from there, flashing home).
    // Routes between the dashboard and the new screen are pruned afterward,
    // keeping the stack at the same two-deep depth.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => screen),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = Provider.of<AuthProvider>(context, listen: false).user?.role ?? 'student';
    final l10n = AppLocalizations.of(context);

    List<MapEntry<NavTab, NavItemData>> entries;
    CenterActionData? center;

    switch (role) {
      case 'admin':
        center = CenterActionData(
          icon: Icons.rule_folder_rounded,
          onTap: () => _switchTo(context, const LeaveApprovalScreen()),
        );
        entries = [
          MapEntry(NavTab.home, NavItemData(icon: Icons.home_rounded, label: l10n.navHome, onTap: () => _goHome(context))),
          MapEntry(NavTab.users, NavItemData(icon: Icons.group_rounded, label: l10n.navUsers, onTap: () => _switchTo(context, const UserManagementScreen()))),
          MapEntry(NavTab.chat, NavItemData(icon: Icons.chat_bubble_rounded, label: l10n.navChat, onTap: () => _switchTo(context, const ChatListScreen()))),
          MapEntry(NavTab.announcements, NavItemData(icon: Icons.campaign_rounded, label: l10n.navAnnounce, onTap: () => _switchTo(context, const AnnouncementsScreen()))),
        ];
        break;

      case 'superadmin':
        center = CenterActionData(
          icon: Icons.payments_rounded,
          onTap: () => _switchTo(context, const PaymentsScreen()),
        );
        entries = [
          MapEntry(NavTab.home, NavItemData(icon: Icons.home_rounded, label: l10n.navHome, onTap: () => _goHome(context))),
          MapEntry(NavTab.applications, NavItemData(icon: Icons.how_to_reg_rounded, label: l10n.navApplications, onTap: () => _switchTo(context, const ApplicationsScreen()))),
          MapEntry(NavTab.chat, NavItemData(icon: Icons.chat_bubble_rounded, label: l10n.navChat, onTap: () => _switchTo(context, const ChatListScreen()))),
          MapEntry(NavTab.account, NavItemData(icon: Icons.settings_rounded, label: l10n.navAccount, onTap: () => _switchTo(context, const SettingsScreen()))),
        ];
        break;

      case 'teacher':
        center = CenterActionData(
          icon: Icons.fact_check_rounded,
          onTap: () => _switchTo(context, const AttendanceScreen()),
        );
        entries = [
          MapEntry(NavTab.home, NavItemData(icon: Icons.home_rounded, label: l10n.navHome, onTap: () => _goHome(context))),
          MapEntry(NavTab.academics, NavItemData(icon: Icons.school_rounded, label: l10n.navAcademic, onTap: () => _switchTo(context, const TeacherAcademicsHubScreen()))),
          MapEntry(NavTab.chat, NavItemData(icon: Icons.chat_bubble_rounded, label: l10n.navChat, onTap: () => _switchTo(context, const ChatListScreen()))),
          MapEntry(NavTab.students, NavItemData(icon: Icons.group_add_rounded, label: l10n.navStudents, onTap: () => _switchTo(context, const TeacherManageStudentsScreen()))),
        ];
        break;

      case 'student':
      default:
        center = CenterActionData(
          icon: Icons.school_rounded,
          onTap: () => _switchTo(context, const StudentAcademicsHubScreen()),
        );
        entries = [
          MapEntry(NavTab.home, NavItemData(icon: Icons.home_rounded, label: l10n.navHome, onTap: () => _goHome(context))),
          MapEntry(NavTab.schedule, NavItemData(icon: Icons.calendar_month_rounded, label: l10n.navSchedule, onTap: () => _switchTo(context, const StudentScheduleScreen()))),
          MapEntry(NavTab.chat, NavItemData(icon: Icons.chat_bubble_rounded, label: l10n.navChat, onTap: () => _switchTo(context, const ChatListScreen()))),
          MapEntry(NavTab.account, NavItemData(icon: Icons.settings_rounded, label: l10n.navProfile, onTap: () => _switchTo(context, const SettingsScreen()))),
        ];
    }

    final currentIndex = entries.indexWhere((e) => e.key == active);

    return AppBottomNav(
      currentIndex: currentIndex,
      centerAction: center,
      items: entries.map((e) => e.value).toList(),
    );
  }
}
