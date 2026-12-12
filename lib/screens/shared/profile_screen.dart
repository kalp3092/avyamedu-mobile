import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  String _roleLabel(BuildContext context, String role) {
    final l10n = AppLocalizations.of(context);
    switch (role) {
      case 'superadmin':
        return l10n.settingsRoleSuperadmin;
      case 'admin':
        return l10n.settingsRoleAdmin;
      case 'teacher':
        return l10n.settingsRoleTeacher;
      case 'student':
        return l10n.settingsRoleStudent;
      default:
        return role;
    }
  }

  Widget _infoRow(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppConstants.onSurfaceVariant),
          const SizedBox(width: AppConstants.spaceMd),
          Text(
            label,
            style: GoogleFonts.inter(
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: Text(
          l10n.profileTitle,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        actions: const [LanguageToggle()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppConstants.primary.withOpacity(0.1),
                    backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                    child: user?.avatar == null
                        ? Text(
                            user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                            style: const TextStyle(color: AppConstants.primary, fontSize: 28, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  Text(
                    user?.fullName ?? l10n.profileUser,
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppConstants.onSurface),
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppConstants.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _roleLabel(context, user?.role ?? ''),
                      style: GoogleFonts.inter(
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppConstants.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  _infoRow(Icons.email_outlined, l10n.profileEmail, user?.email),
                  const Divider(height: 1),
                  _infoRow(Icons.phone_outlined, l10n.profilePhone, user?.phone),
                  if (user?.grade != null) const Divider(height: 1),
                  _infoRow(Icons.class_outlined, l10n.profileClass, user?.grade != null ? '${user?.grade}-${user?.section}' : null),
                  if (user?.rollNumber != null) const Divider(height: 1),
                  if (user?.subjects != null && user!.subjects!.isNotEmpty) const Divider(height: 1),
                  if (user?.subjects != null && user!.subjects!.isNotEmpty)
                    _infoRow(Icons.menu_book_outlined, l10n.adminUsersDepartmentSubjects, user.subjects!.join(', ')),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            ElevatedButton.icon(
              onPressed: () async {
                await authProvider.logout();
                Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
              },
              icon: const Icon(Icons.logout, size: 18),
              label: Text(
                l10n.commonSignOut,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.errorContainer,
                foregroundColor: AppConstants.onErrorContainer,
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
