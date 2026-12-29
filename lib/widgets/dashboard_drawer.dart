import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../providers/auth_provider.dart';
import '../l10n/generated/app_localizations.dart';
import 'language_toggle.dart';
import '../screens/shared/settings_screen.dart';
import '../screens/admin/statistics_screen.dart';

class DashboardDrawer extends StatelessWidget {
  final int unreadNotificationsCount;
  final VoidCallback? onNotificationsClosed;

  const DashboardDrawer({
    Key? key,
    this.unreadNotificationsCount = 0,
    this.onNotificationsClosed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final l10n = AppLocalizations.of(context);
    final isGu = authProvider.currentLanguage == 'gu';

    final initial = (user != null && user.fullName.isNotEmpty)
        ? user.fullName[0].toUpperCase()
        : '?';

    String roleDisplay;
    switch (user?.role) {
      case 'teacher':
        roleDisplay = l10n.settingsRoleTeacher;
        break;
      case 'admin':
        roleDisplay = l10n.settingsRoleAdmin;
        break;
      case 'superadmin':
        roleDisplay = l10n.settingsRoleSuperadmin;
        break;
      case 'student':
      default:
        roleDisplay = user?.grade != null
            ? l10n.studentDashGradeLabel(user!.grade.toString(), user.section.toString())
            : l10n.studentDashStudentFallback;
        break;
    }

    return Drawer(
      backgroundColor: AppConstants.surface,
      elevation: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Organization Branding Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
              decoration: BoxDecoration(
                color: AppConstants.primary.withOpacity(0.05),
                border: Border(bottom: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.4))),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: (user?.orgLogoUrl != null && user!.orgLogoUrl!.isNotEmpty)
                        ? Image.network(
                            user.orgLogoUrl!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset('assets/images/logo.png', width: 36, height: 36, fit: BoxFit.cover),
                          )
                        : Image.asset('assets/images/logo.png', width: 36, height: 36, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      (user?.orgName != null && user!.orgName!.isNotEmpty) ? user.orgName! : 'Avyam Edu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppConstants.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Header with User Info & Close Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppConstants.primary.withOpacity(0.12),
                    backgroundImage: (user?.avatar ?? user?.orgLogoUrl) != null
                        ? NetworkImage((user?.avatar ?? user?.orgLogoUrl)!)
                        : null,
                    child: (user?.avatar ?? user?.orgLogoUrl) == null
                        ? Text(
                            initial,
                            style: const TextStyle(
                              color: AppConstants.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? (user?.orgName ?? l10n.commonUserFallback),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppConstants.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppConstants.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            roleDisplay,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22, color: AppConstants.onSurfaceVariant),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppConstants.outlineVariant),

            // Language Switcher Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppConstants.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.translate_rounded, size: 18, color: AppConstants.primary),
                        const SizedBox(width: 8),
                        Text(
                          isGu ? 'ભાષા' : 'Language (ભાષા)',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppConstants.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const LanguageToggle(margin: EdgeInsets.zero),
                  ],
                ),
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _drawerTile(
                    icon: Icons.manage_accounts_outlined,
                    title: l10n.settingsAccountTitle,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      );
                    },
                  ),
                  if ((user?.role.toString().toLowerCase() == 'student') ||
                      (user?.role != 'teacher' && user?.role != 'admin' && user?.role != 'superadmin' &&
                          (user?.studentId != null || user?.grade != null)))
                    _drawerTile(
                      icon: Icons.report_problem_outlined,
                      title: l10n.settingsMenuComplaintsTitle,
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen(initialComplaintsView: true)),
                        );
                      },
                    ),
                  if (user?.role == 'admin')
                    _drawerTile(
                      icon: Icons.query_stats_rounded,
                      title: l10n.statsTitle,
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const StatisticsScreen()),
                        );
                      },
                    ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppConstants.outlineVariant),

            // Logout & App Version Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      // Grab the navigator first: the drawer's own context is gone once it closes.
                      final nav = Navigator.of(context);
                      nav.pop();
                      await authProvider.logout();
                      nav.pushNamedAndRemoveUntil('/login', (route) => false);
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18, color: AppConstants.error),
                    label: Text(
                      l10n.commonSignOut,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.error,
                      ),
                    ),
                  ),
                  Text(
                    'v${AppConstants.appVersion}',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerTile({
    required IconData icon,
    required String title,
    int badgeCount = 0,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        dense: true,
        leading: Icon(icon, color: AppConstants.primary, size: 22),
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppConstants.onSurface,
          ),
        ),
        trailing: badgeCount > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppConstants.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              )
            : const Icon(Icons.chevron_right_rounded, size: 20, color: AppConstants.outline),
        onTap: onTap,
      ),
    );
  }
}
