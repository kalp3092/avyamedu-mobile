import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../providers/auth_provider.dart';
import '../l10n/generated/app_localizations.dart';

String _roleLabel(AppLocalizations l10n, String role) {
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

String _homeRouteFor(String? role) {
  switch (role) {
    case 'student':
      return '/student/dashboard';
    case 'teacher':
      return '/teacher/dashboard';
    case 'admin':
      return '/admin/dashboard';
    case 'superadmin':
      return '/superadmin/dashboard';
    default:
      return '/login';
  }
}

Future<void> showAccountSwitchSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AccountSwitchSheet(),
  );
}

class _AccountSwitchSheet extends StatefulWidget {
  const _AccountSwitchSheet();

  @override
  State<_AccountSwitchSheet> createState() => _AccountSwitchSheetState();
}

class _AccountSwitchSheetState extends State<_AccountSwitchSheet> {
  bool _isLoading = true;
  bool _isSwitching = false;
  String? _switchingId;
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _linkedRoles = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.fetchLinkedProfiles();
    final linked = List<Map<String, dynamic>>.from(authProvider.linkedProfiles);
    final linkedIds = linked.map((p) => p['id']?.toString()).toSet();
    final accounts = (await authProvider.savedAccountsExcludingCurrent())
        .where((a) => !linkedIds.contains(a['user']?['id']?.toString()))
        .toList();
    if (mounted) {
      setState(() {
        _linkedRoles = linked;
        _accounts = accounts;
        _isLoading = false;
      });
    }
  }

  Future<void> _switchLinkedRole(Map<String, dynamic> profile) async {
    final userId = profile['id']?.toString();
    if (userId == null) return;
    setState(() {
      _isSwitching = true;
      _switchingId = userId;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.switchRole(userId);
    if (!mounted) return;
    if (success) {
      final role = profile['role']?.toString();
      Navigator.of(context).pushNamedAndRemoveUntil(_homeRouteFor(role), (route) => false);
    } else {
      setState(() {
        _isSwitching = false;
        _switchingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).accountSwitchFailed)));
    }
  }

  Future<void> _switchTo(Map<String, dynamic> account) async {
    final userId = account['user']?['id']?.toString();
    if (userId == null) return;
    setState(() {
      _isSwitching = true;
      _switchingId = userId;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.switchToAccount(userId);

    if (!mounted) return;
    if (success) {
      final role = account['user']?['role']?.toString();
      Navigator.of(context).pushNamedAndRemoveUntil(_homeRouteFor(role), (route) => false);
    } else {
      setState(() {
        _isSwitching = false;
        _switchingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).accountSwitchFailed)));
    }
  }

  Future<void> _addExistingAccount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logoutKeepingSavedAccounts();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 520),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
        decoration: const BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: AppConstants.spaceSm),
                decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.swap_horiz_rounded, color: AppConstants.primary),
                const SizedBox(width: AppConstants.spaceSm),
                Text(
                  l10n.accountSwitchTitle,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Flexible(
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppConstants.spaceLg),
                      child: Center(child: CircularProgressIndicator(color: AppConstants.primary)),
                    )
                  : (_linkedRoles.isEmpty && _accounts.isEmpty)
                      ? Container(
                          padding: const EdgeInsets.all(AppConstants.spaceLg),
                          decoration: BoxDecoration(
                            color: AppConstants.background,
                            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                          ),
                          child: Text(
                            l10n.accountSwitchNoOtherProfiles,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                          ),
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            if (_linkedRoles.isNotEmpty) ...[
                              Text(
                                l10n.accountSwitchLinkedRoles,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: AppConstants.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._linkedRoles.map((p) {
                                final userId = p['id']?.toString() ?? '';
                                final name = p['full_name']?.toString() ?? l10n.profileUser;
                                final role = p['role']?.toString() ?? '';
                                final email = p['email']?.toString() ?? '';
                                final isSwitchingThis = _isSwitching && _switchingId == userId;
                                final roleColor = role == 'teacher' ? AppConstants.secondary : AppConstants.primary;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: GestureDetector(
                                    onTap: _isSwitching ? null : () => _switchLinkedRole(p),
                                    child: Container(
                                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                                      decoration: BoxDecoration(
                                        color: roleColor.withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                        border: Border.all(color: roleColor.withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: roleColor.withValues(alpha: 0.14),
                                            child: Icon(
                                              role == 'admin' ? Icons.admin_panel_settings_rounded : Icons.school_rounded,
                                              size: 20,
                                              color: roleColor,
                                            ),
                                          ),
                                          const SizedBox(width: AppConstants.spaceMd),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                                const SizedBox(height: 2),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                                  decoration: BoxDecoration(color: roleColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
                                                  child: Text(_roleLabel(l10n, role).toUpperCase(), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: roleColor))),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(email, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                                              ],
                                            ),
                                          ),
                                          if (isSwitchingThis)
                                            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: roleColor))
                                          else
                                            Icon(Icons.chevron_right_rounded, color: roleColor),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              if (_accounts.isNotEmpty) const SizedBox(height: 8),
                            ],
                            if (_accounts.isNotEmpty) ...[
                              if (_linkedRoles.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    l10n.accountSwitchSavedAccounts,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: AppConstants.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ..._accounts.map((account) {
                                final userJson = account['user'] as Map<String, dynamic>? ?? {};
                                final userId = userJson['id']?.toString() ?? '';
                                final name = userJson['full_name']?.toString() ?? l10n.profileUser;
                                final role = userJson['role']?.toString() ?? '';
                                final email = userJson['email']?.toString() ?? '';
                                final avatar = userJson['avatar']?.toString();
                                final isSwitchingThis = _isSwitching && _switchingId == userId;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: GestureDetector(
                                    onTap: _isSwitching ? null : () => _switchTo(account),
                                    child: Container(
                                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                                      decoration: BoxDecoration(
                                        color: AppConstants.background,
                                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                        border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: AppConstants.primary.withValues(alpha: 0.1),
                                            backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                                            child: avatar == null
                                                ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'U', style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold))
                                                : null,
                                          ),
                                          const SizedBox(width: AppConstants.spaceMd),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                                const SizedBox(height: 2),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                                  decoration: BoxDecoration(color: AppConstants.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(4)),
                                                  child: Text(_roleLabel(l10n, role).toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppConstants.primary))),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(email, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                                              ],
                                            ),
                                          ),
                                          if (isSwitchingThis)
                                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.primary))
                                          else
                                            const Icon(Icons.chevron_right_rounded, color: AppConstants.outline),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            OutlinedButton.icon(
              onPressed: _isSwitching ? null : _addExistingAccount,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: Text(l10n.accountSwitchAddExisting, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppConstants.primary,
                side: const BorderSide(color: AppConstants.primary, width: 1.4, style: BorderStyle.solid),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
