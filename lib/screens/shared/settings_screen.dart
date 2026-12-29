import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../constants/complaint_data.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/cache_service.dart';
import '../../widgets/account_switch_sheet.dart';
import '../../widgets/launch_logo_overlay.dart';
import '../teacher/teacher_manage_students_screen.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

enum _SettingsView { menu, orgBranding, credentials, preferences, support, academicProfile, language, complaints }

class SettingsScreen extends StatefulWidget {
  final bool initialComplaintsView;
  const SettingsScreen({Key? key, this.initialComplaintsView = false}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  _SettingsView _view = _SettingsView.menu;

  // Preferences - local-only state (mirrors the web app, which doesn't persist these either)
  bool _pushEnabled = true;
  bool _emailEnabled = false;

  // Credentials form
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _credentialsError;
  late TextEditingController _orgNameController;
  bool _orgNameDirty = false;
  String _lastSyncedOrgName = '';
  bool _isSyncingOrgName = false;
  bool _isSaving = false;
  bool _isChangingLanguage = false;
  bool _uploadingOrgLogo = false;
  bool _savingOrgName = false;

  Map<String, dynamic>? _teacherStats;

  // Student Complaints state
  List<dynamic> _studentComplaintsList = [];
  bool _loadingStudentComplaints = false;
  String? _complaintsError;

  Future<void> _fetchStudentComplaints() async {
    setState(() {
      _loadingStudentComplaints = true;
      _complaintsError = null;
    });
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final res = await apiService.get('/attendance/complaints/my');
      if (res.statusCode == 200 && mounted) {
        final list = jsonDecode(res.body);
        setState(() {
          _studentComplaintsList = list is List ? list : [];
          _loadingStudentComplaints = false;
        });
      } else {
        if (mounted) {
          setState(() {
            _loadingStudentComplaints = false;
            _complaintsError = AppLocalizations.of(context).settingsComplaintsLoadFailed;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingStudentComplaints = false;
          _complaintsError = AppLocalizations.of(context).settingsComplaintsConnectError;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    _firstNameController = TextEditingController(text: user?.firstName ?? '');
    _lastNameController = TextEditingController(text: user?.lastName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _lastSyncedOrgName = user?.orgName ?? '';
    _orgNameController = TextEditingController(text: _lastSyncedOrgName);
    _orgNameController.addListener(_onOrgNameChanged);
    if (widget.initialComplaintsView) {
      _view = _SettingsView.complaints;
      _fetchStudentComplaints();
    }
    final roleLower = (user?.role ?? '').trim().toLowerCase();
    if (roleLower == 'teacher') {
      _fetchTeacherStats();
    }
  }

  void _onOrgNameChanged() {
    if (_isSyncingOrgName) return;
    _orgNameDirty = _orgNameController.text != _lastSyncedOrgName;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final incomingOrgName = Provider.of<AuthProvider>(context).user?.orgName ?? '';
    if (incomingOrgName != _lastSyncedOrgName) {
      _lastSyncedOrgName = incomingOrgName;
      if (!_orgNameDirty && _orgNameController.text != incomingOrgName) {
        _isSyncingOrgName = true;
        _orgNameController.value = TextEditingValue(
          text: incomingOrgName,
          selection: TextSelection.collapsed(offset: incomingOrgName.length),
        );
        _isSyncingOrgName = false;
      }
    }
  }

  Future<void> _fetchTeacherStats() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final res = await apiService.get('/teachers/stats');
      if (res.statusCode == 200 && mounted) {
        setState(() => _teacherStats = Map<String, dynamic>.from(jsonDecode(res.body)));
      }
    } catch (e) {
      print('Failed to load teacher profile stats: $e');
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _orgNameController.removeListener(_onOrgNameChanged);
    _orgNameController.dispose();
    super.dispose();
  }

  String _roleLabel(String role) {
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

  String _viewTitle() {
    final l10n = AppLocalizations.of(context);
    switch (_view) {
      case _SettingsView.orgBranding:
        return l10n.settingsOrgTitle;
      case _SettingsView.credentials:
        return l10n.settingsTitleCredentials;
      case _SettingsView.preferences:
        return l10n.settingsTitlePreferences;
      case _SettingsView.support:
        return l10n.settingsTitleSupport;
      case _SettingsView.academicProfile:
        return l10n.settingsTitleAcademicProfile;
      case _SettingsView.language:
        return l10n.settingsLanguageMenuTitle;
      case _SettingsView.complaints:
        return l10n.settingsMenuComplaintsTitle;
      case _SettingsView.menu:
        return l10n.settingsAccountTitle;
    }
  }

  Future<void> _confirmLogout() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
        title: Text(l10n.settingsSignOutTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
        content: Text(l10n.settingsSignOutConfirm, style: GoogleFonts.inter()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.settingsSignOutTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.error, fontWeight: FontWeight.bold))),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await Provider.of<AuthProvider>(context, listen: false).logout();
      if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  Future<void> _saveCredentials() async {
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final phone = _phoneController.text.trim();
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;

    final emailChanged = email != (user?.email ?? '').trim().toLowerCase();
    final phoneChanged = phone != (user?.phone ?? '').trim();
    final passwordChanged = newPassword.isNotEmpty;

    if ((emailChanged || phoneChanged || passwordChanged) && currentPassword.isEmpty) {
      setState(() => _credentialsError = l10n.settingsCurrentPasswordRequired);
      return;
    }

    setState(() {
      _isSaving = true;
      _credentialsError = null;
    });

    final error = await authProvider.updateCredentials(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      currentPassword: currentPassword.isNotEmpty ? currentPassword : null,
      newPassword: newPassword.isNotEmpty ? newPassword : null,
    );

    if (!mounted) return;
    if (error == null) {
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {
        _isSaving = false;
        _credentialsError = null;
        _view = _SettingsView.menu;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.settingsProfileUpdated)));
    } else {
      setState(() {
        _isSaving = false;
        _credentialsError = error;
      });
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse('https://avyamlabs.com/privacy-policy/');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Could not launch privacy policy: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.account),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_view != _SettingsView.menu) {
              setState(() => _view = _SettingsView.menu);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(_viewTitle(), style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: switch (_view) {
          _SettingsView.menu => _buildMenu(user),
          _SettingsView.orgBranding => _buildOrgBranding(user),
          _SettingsView.credentials => _buildCredentials(),
          _SettingsView.preferences => _buildPreferences(),
          _SettingsView.support => _buildSupport(),
          _SettingsView.academicProfile => _buildAcademicProfile(user),
          _SettingsView.language => _buildLanguage(),
          _SettingsView.complaints => _buildComplaintsView(),
        },
      ),
    );
  }

  Widget _buildMenu(dynamic user) {
    final l10n = AppLocalizations.of(context);
    final roleLower = (user?.role?.toString() ?? '').trim().toLowerCase();
    final isStudent = roleLower == 'student' ||
        (roleLower != 'teacher' && roleLower != 'admin' && roleLower != 'superadmin' &&
            (user?.studentId != null || user?.grade != null));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          decoration: BoxDecoration(
            color: AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppConstants.radiusXl),
            border: Border.all(color: AppConstants.outlineVariant),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppConstants.primaryContainer,
                backgroundImage: (user?.avatar ?? user?.orgLogoUrl) != null
                    ? NetworkImage((user?.avatar ?? user?.orgLogoUrl)!)
                    : null,
                child: (user?.avatar ?? user?.orgLogoUrl) == null
                    ? Text(
                        user?.fullName?.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                        style: const TextStyle(color: AppConstants.onPrimaryContainer, fontSize: 28, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Text(
                user?.fullName ?? l10n.commonUserFallback,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
              ),
              if (user?.orgName != null && user!.orgName!.isNotEmpty) ...[
                const SizedBox(height: 2.0),
                Text(
                  user.orgName!,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                ),
              ],
              const SizedBox(height: 4.0),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  _roleLabel(user?.role ?? ''),
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppConstants.onPrimaryContainer)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),
        if (isStudent) ...[
          _menuTile(
            icon: Icons.report_problem_outlined,
            iconColor: const Color(0xFFF59E0B),
            title: l10n.settingsMenuComplaintsTitle,
            subtitle: l10n.settingsMenuComplaintsSubtitle,
            onTap: () {
              _fetchStudentComplaints();
              setState(() => _view = _SettingsView.complaints);
            },
          ),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        if (roleLower == 'admin') ...[
          _menuTile(
            icon: Icons.apartment_rounded,
            iconColor: AppConstants.primary,
            title: l10n.settingsOrgTitle,
            subtitle: l10n.settingsOrgSubtitle,
            onTap: () {
              final currentOrgName = user?.orgName ?? '';
              _lastSyncedOrgName = currentOrgName;
              _orgNameDirty = false;
              _isSyncingOrgName = true;
              _orgNameController.value = TextEditingValue(
                text: currentOrgName,
                selection: TextSelection.collapsed(offset: currentOrgName.length),
              );
              _isSyncingOrgName = false;
              setState(() => _view = _SettingsView.orgBranding);
            },
          ),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        if (roleLower == 'teacher') ...[
          _menuTile(
            icon: Icons.badge_outlined,
            iconColor: AppConstants.primary,
            title: l10n.settingsMenuMyProfileTitle,
            subtitle: l10n.settingsMenuMyProfileSubtitle,
            onTap: () => setState(() => _view = _SettingsView.academicProfile),
          ),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        _menuTile(
          icon: Icons.account_circle_outlined,
          iconColor: AppConstants.primary,
          title: l10n.settingsMenuCredentialsTitle,
          subtitle: l10n.settingsMenuCredentialsSubtitle,
          onTap: () {
            final u = Provider.of<AuthProvider>(context, listen: false).user;
            _firstNameController.text = u?.firstName ?? '';
            _lastNameController.text = u?.lastName ?? '';
            _emailController.text = u?.email ?? '';
            _phoneController.text = u?.phone ?? '';
            _currentPasswordController.clear();
            _newPasswordController.clear();
            _confirmPasswordController.clear();
            _credentialsError = null;
            setState(() => _view = _SettingsView.credentials);
          },
        ),
        const SizedBox(height: AppConstants.spaceSm),
        _menuTile(
          icon: Icons.notifications_active_outlined,
          iconColor: AppConstants.secondary,
          title: l10n.settingsMenuPreferencesTitle,
          subtitle: l10n.settingsMenuPreferencesSubtitle,
          onTap: () => setState(() => _view = _SettingsView.preferences),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        _menuTile(
          icon: Icons.language_rounded,
          iconColor: AppConstants.secondary,
          title: l10n.settingsLanguageMenuTitle,
          subtitle: l10n.settingsLanguageMenuSubtitle,
          onTap: () => setState(() => _view = _SettingsView.language),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (roleLower == 'teacher') ...[
          _menuTile(
            icon: Icons.group_add_outlined,
            iconColor: AppConstants.secondary,
            title: l10n.settingsMenuManageStudentsTitle,
            subtitle: l10n.settingsMenuManageStudentsSubtitle,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherManageStudentsScreen())),
          ),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        if (roleLower == 'teacher' || roleLower == 'admin') ...[
          _menuTile(
            icon: Icons.swap_horiz_rounded,
            iconColor: AppConstants.secondary,
            title: l10n.settingsMenuSwitchAccountTitle,
            subtitle: l10n.settingsMenuSwitchAccountSubtitle,
            onTap: () => showAccountSwitchSheet(context),
          ),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        _menuTile(
          icon: Icons.help_center_outlined,
          iconColor: AppConstants.primary,
          title: l10n.settingsMenuHelpTitle,
          subtitle: l10n.settingsMenuHelpSubtitle,
          onTap: () => setState(() => _view = _SettingsView.support),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        _menuTile(
          icon: Icons.privacy_tip_outlined,
          iconColor: AppConstants.primary,
          title: l10n.settingsMenuPrivacyPolicyTitle,
          subtitle: l10n.settingsMenuPrivacyPolicySubtitle,
          onTap: _openPrivacyPolicy,
        ),
        const SizedBox(height: AppConstants.spaceSm),
        _menuTile(
          icon: Icons.logout_rounded,
          iconColor: AppConstants.error,
          title: l10n.settingsMenuLogoutTitle,
          subtitle: l10n.settingsMenuLogoutSubtitle,
          titleColor: AppConstants.error,
          background: AppConstants.errorContainer.withOpacity(0.4),
          onTap: _confirmLogout,
        ),
        if (roleLower != 'superadmin') ...[
          const SizedBox(height: AppConstants.spaceSm),
          _menuTile(
            icon: Icons.delete_forever_rounded,
            iconColor: AppConstants.error,
            title: l10n.settingsMenuDeleteAccountTitle,
            subtitle: l10n.settingsMenuDeleteAccountSubtitle,
            titleColor: AppConstants.error,
            background: AppConstants.errorContainer.withOpacity(0.4),
            onTap: _confirmDeleteAccount,
          ),
        ],
      ],
    );
  }

  // Google Play requires an in-app way to delete an account.
  // GET /auth/me/deletion-info tells us what will be deleted; DELETE /auth/me needs the password.
  Future<void> _confirmDeleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final api = Provider.of<ApiService>(context, listen: false);

    String scope = 'account';
    String? orgName;
    try {
      final res = await api.get('/auth/me/deletion-info');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        scope = data['scope']?.toString() ?? 'account';
        orgName = data['org_name']?.toString();
      }
    } catch (_) {}
    if (!mounted) return;
    final isOrg = scope == 'organization';

    final passwordController = TextEditingController();
    final orgController = TextEditingController();
    String? error;
    bool busy = false;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
          title: Text(l10n.deleteAccountTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOrg ? l10n.deleteOrgBody(orgName ?? '') : l10n.deleteAccountBody,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, height: 1.45)),
                ),
                const SizedBox(height: 12),
                if (isOrg) ...[
                  TextField(
                    controller: orgController,
                    decoration: InputDecoration(labelText: l10n.deleteOrgTypeName, hintText: orgName),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l10n.deleteAccountPassword),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!, style: const TextStyle(color: AppConstants.error, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (passwordController.text.isEmpty) {
                        setDialogState(() => error = l10n.deleteAccountPasswordRequired);
                        return;
                      }
                      setDialogState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final res = await api.deleteWithBody('/auth/me', {
                          'password': passwordController.text,
                          'confirm_org_name': orgController.text,
                        });
                        if (res.statusCode == 200) {
                          if (ctx.mounted) Navigator.pop(ctx, true);
                          return;
                        }
                        String msg = l10n.deleteAccountFailed;
                        try {
                          msg = (jsonDecode(res.body)['detail'] ?? msg).toString();
                        } catch (_) {}
                        setDialogState(() {
                          error = msg;
                          busy = false;
                        });
                      } catch (_) {
                        setDialogState(() {
                          error = l10n.deleteAccountFailed;
                          busy = false;
                        });
                      }
                    },
              child: Text(
                isOrg ? l10n.deleteOrgButton : l10n.deleteAccountButton,
                style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.error, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );

    passwordController.dispose();
    orgController.dispose();

    if (deleted == true && mounted) {
      await Provider.of<AuthProvider>(context, listen: false).logout();
      if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  Widget _menuTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
    Color? background,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: background ?? AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: AppConstants.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: titleColor ?? AppConstants.onSurface)),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppConstants.outline),
          ],
        ),
      ),
    );
  }

  Widget _buildCredentials() {
    final l10n = AppLocalizations.of(context);
    final user = Provider.of<AuthProvider>(context).user;
    final phoneRequired = user?.phone != null && user!.phone!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_credentialsError != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppConstants.errorContainer,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppConstants.onErrorContainer, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _credentialsError!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            TextFormField(
              controller: _firstNameController,
              decoration: InputDecoration(labelText: l10n.settingsFirstName),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.settingsRequired : null,
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _lastNameController,
              decoration: InputDecoration(labelText: l10n.settingsLastName),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.settingsRequired : null,
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l10n.settingsEmailLabel),
              validator: (v) {
                final trimmed = v?.trim() ?? '';
                if (trimmed.isEmpty) return l10n.settingsRequired;
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(trimmed)) {
                  return l10n.settingsEmailInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: phoneRequired ? l10n.settingsPhoneNumber : l10n.settingsPhoneOptionalHint,
              ),
              validator: (v) {
                final trimmed = v?.trim() ?? '';
                if (trimmed.isEmpty) return null;
                if (!RegExp(r'^[+\d][\d\s-]{6,18}$').hasMatch(trimmed)) {
                  return l10n.settingsPhoneInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spaceLg),
            const Divider(height: 1),
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              l10n.settingsPasswordSecurityHeader,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppConstants.onSurface,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _currentPasswordController,
              obscureText: _obscureCurrentPassword,
              decoration: InputDecoration(
                labelText: l10n.settingsCurrentPassword,
                suffixIcon: IconButton(
                  tooltip: _obscureCurrentPassword ? l10n.settingsShowPassword : l10n.settingsHidePassword,
                  icon: Icon(_obscureCurrentPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscureCurrentPassword = !_obscureCurrentPassword),
                ),
              ),
              validator: (v) {
                final emailChanged = _emailController.text.trim().toLowerCase() != (user?.email ?? '').trim().toLowerCase();
                final phoneChanged = _phoneController.text.trim() != (user?.phone ?? '').trim();
                final passwordChanged = _newPasswordController.text.isNotEmpty;
                if ((emailChanged || phoneChanged || passwordChanged) && (v == null || v.isEmpty)) {
                  return l10n.settingsCurrentPasswordRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _newPasswordController,
              obscureText: _obscureNewPassword,
              decoration: InputDecoration(
                labelText: l10n.settingsNewPassword,
                suffixIcon: IconButton(
                  tooltip: _obscureNewPassword ? l10n.settingsShowPassword : l10n.settingsHidePassword,
                  icon: Icon(_obscureNewPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                ),
              ),
              validator: (v) {
                if (v != null && v.isNotEmpty && v.length < 8) {
                  return l10n.settingsPasswordTooShort;
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirmPassword,
              decoration: InputDecoration(
                labelText: l10n.settingsConfirmNewPassword,
                suffixIcon: IconButton(
                  tooltip: _obscureConfirmPassword ? l10n.settingsShowPassword : l10n.settingsHidePassword,
                  icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                ),
              ),
              validator: (v) {
                if (_newPasswordController.text.isNotEmpty && v != _newPasswordController.text) {
                  return l10n.settingsPasswordsDoNotMatch;
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spaceLg),
            ElevatedButton(
              onPressed: _isSaving
                  ? null
                  : () {
                      if (_formKey.currentState!.validate()) _saveCredentials();
                    },
              child: _isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(l10n.settingsSaveProfileChanges, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferences() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _pushEnabled,
            onChanged: (v) => setState(() => _pushEnabled = v),
            activeColor: AppConstants.primary,
            title: Text(l10n.settingsPushTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.onSurface))),
            subtitle: Text(l10n.settingsPushSubtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant))),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _emailEnabled,
            onChanged: (v) => setState(() => _emailEnabled = v),
            activeColor: AppConstants.primary,
            title: Text(l10n.settingsEmailTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.onSurface))),
            subtitle: Text(l10n.settingsEmailSubtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant))),
          ),
        ],
      ),
    );
  }

  Widget _buildSupport() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLow, borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsFaqTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              const SizedBox(height: 4.0),
              Text(
                l10n.settingsFaqSubtitle,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLow, borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsMenuPrivacyPolicyTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              const SizedBox(height: 4.0),
              Text(
                l10n.settingsMenuPrivacyPolicySubtitle,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant)),
              ),
              const SizedBox(height: 8.0),
              InkWell(
                onTap: _openPrivacyPolicy,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'https://avyamlabs.com/privacy-policy/',
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.primary, decoration: TextDecoration.underline)),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.open_in_new, size: 12, color: AppConstants.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLanguage() {
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final current = authProvider.user?.preferredLanguage ?? 'en';

    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.languageSectionTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.onSurface))),
          const SizedBox(height: 4.0),
          Text(l10n.languageSectionSubtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant))),
          const SizedBox(height: AppConstants.spaceLg),
          Row(
            children: [
              Expanded(child: _languageOption(code: 'en', label: l10n.languageEnglish, selected: current == 'en')),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(child: _languageOption(code: 'gu', label: l10n.languageGujarati, selected: current == 'gu')),
            ],
          ),
          if (_isChangingLanguage) ...[
            const SizedBox(height: AppConstants.spaceLg),
            const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          ],
        ],
      ),
    );
  }

  Widget _languageOption({required String code, required String label, required bool selected}) {
    return GestureDetector(
      onTap: (_isChangingLanguage || selected) ? null : () => _selectLanguage(code),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: selected ? AppConstants.primaryContainer : AppConstants.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: selected ? AppConstants.primary : AppConstants.outlineVariant, width: selected ? 1.5 : 1),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.inter(
            textStyle: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: selected ? AppConstants.onPrimaryContainer : AppConstants.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectLanguage(String code) async {
    setState(() => _isChangingLanguage = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.changeLanguage(code);
    if (!mounted) return;
    setState(() => _isChangingLanguage = false);
    if (authProvider.user?.preferredLanguage != code) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).languageUpdateFailed)));
    }
  }

  Widget _buildAcademicProfile(dynamic user) {
    final l10n = AppLocalizations.of(context);
    final qualifications = (user?.qualifications as List?) ?? [];
    final assignedClasses = (user?.assignedClasses as List?) ?? [];
    final subjects = (user?.subjects as List?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusXl), border: Border.all(color: AppConstants.outlineVariant)),
          child: Column(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppConstants.primaryContainer,
                    backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                    child: user?.avatar == null ? const Icon(Icons.person, size: 44, color: AppConstants.onPrimaryContainer) : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: AppConstants.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                      child: const Icon(Icons.verified, size: 14, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Text(user?.fullName ?? l10n.settingsTeacherFallback, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              const SizedBox(height: 4),
              Text(subjects.isNotEmpty ? subjects.join(', ') : l10n.adminUsersFacultyFallback, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),

        Text(l10n.settingsAssignedClasses, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        const SizedBox(height: AppConstants.spaceSm),
        if (assignedClasses.isEmpty)
          Text(l10n.settingsNoClassesAssignedYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)))
        else
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: assignedClasses.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppConstants.spaceSm),
            itemBuilder: (context, i) {
              final cls = assignedClasses[i];
              final subject = i < subjects.length ? subjects[i] : subjects.first;
              return Container(
                width: 150,
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.settingsClassLabel(cls.toString()), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                    const SizedBox(height: 4),
                    Text(subject.toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppConstants.spaceSm,
          crossAxisSpacing: AppConstants.spaceSm,
          childAspectRatio: 1.6,
          children: [
            _statTile(Icons.groups, l10n.settingsStudentsHandled, '${_teacherStats?['total_students'] ?? 0}'),
            _statTile(Icons.upload_file, l10n.settingsResultsUploaded, '${_teacherStats?['results_uploaded_count'] ?? 0}'),
            _statTile(Icons.description, l10n.settingsHomeworksAssigned, '${_teacherStats?['homework_assigned_count'] ?? 0}'),
            _statTile(Icons.event_available, l10n.settingsPersonalAttendance, '${_teacherStats?['attendance_rate'] ?? 0}%'),
          ],
        ),
        const SizedBox(height: AppConstants.spaceLg),

        Container(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsProfessionalCredentials, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppConstants.onSurface, letterSpacing: 0.3))),
              const SizedBox(height: AppConstants.spaceMd),
              if (qualifications.isEmpty)
                Text(l10n.settingsNotProvided, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)))
              else
                ...qualifications.map((q) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(q.toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurface))),
                    )),
              const Divider(height: AppConstants.spaceLg),
              Text(l10n.settingsContactInformation, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppConstants.onSurface, letterSpacing: 0.3))),
              const SizedBox(height: 8),
              Text(user?.email ?? l10n.settingsNotProvided, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              const SizedBox(height: 2),
              Text(user?.phone ?? l10n.settingsNotProvided, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceSm),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppConstants.primary, size: 18),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
          Text(value, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        ],
      ),
    );
  }

  Widget _buildComplaintsView() {
    final l10n = AppLocalizations.of(context);

    if (_loadingStudentComplaints) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: AppConstants.primary)),
      );
    }

    if (_complaintsError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppConstants.outlineVariant),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: AppConstants.error),
            const SizedBox(height: 12),
            Text(
              _complaintsError!,
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchStudentComplaints,
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white),
              child: Text(l10n.commonTryAgain),
            ),
          ],
        ),
      );
    }

    if (_studentComplaintsList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppConstants.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_rounded, size: 44, color: Color(0xFF047857)),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.studentComplaintsEmptyTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.studentComplaintsEmptySubtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: AppConstants.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsComplaintsTotal(_studentComplaintsList.length),
                      style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.bold, color: const Color(0xFF92400E)),
                    ),
                    Text(
                      l10n.settingsComplaintsSubtitle,
                      style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFFB45309)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        ..._studentComplaintsList.map((item) {
          final date = item['date']?.toString() ?? '';
          final subject = (item['subject']?.toString().isNotEmpty ?? false) ? item['subject'].toString() : l10n.commonGeneralSubject;
          final teacher = (item['teacher_name']?.toString().isNotEmpty ?? false) ? item['teacher_name'].toString() : l10n.commonTeacherFallback;
          final complaintType = item['complaint_type']?.toString() ?? '';
          final complaintText = item['complaint_text']?.toString() ?? '';
          final lines = complaintText.split('\n').where((s) => s.trim().isNotEmpty).toList();

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConstants.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Date and Subject
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Text(
                        subject,
                        style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.bold, color: const Color(0xFF1D4ED8)),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 13, color: Color(0xFF6B7280)),
                        const SizedBox(width: 4),
                        Text(
                          date,
                          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Teacher info
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.person_outline, size: 16, color: Color(0xFF4B5563)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${l10n.studentComplaintsTeacherLabel}: $teacher',
                      style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
                    ),
                  ],
                ),

                if (complaintType.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      complaintType,
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFFB45309)),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                const SizedBox(height: 10),

                // Complaint Items list
                if (lines.isEmpty && complaintType.isEmpty)
                  Text(
                    l10n.settingsComplaintsDefaultLine,
                    style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                  )
                else
                  ...lines.map((line) {
                    final isCustom = line.startsWith('Custom: ');
                    if (isCustom) {
                      final customContent = line.replaceFirst('Custom: ', '');
                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFF6B7280)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.studentComplaintsCustomNote,
                                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF4B5563)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    customContent,
                                    style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF1F2937)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final langCode = Localizations.localeOf(context).languageCode;
                    final displayLine = ComplaintData.formatForDisplay(line, langCode);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(top: 6, right: 10),
                            decoration: const BoxDecoration(
                              color: Color(0xFFEF4444),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              displayLine,
                              style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF1F2937)),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Future<void> _uploadOrgLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.length > AppConstants.maxUploadBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).settingsOrgLogoTooLarge)),
        );
      }
      return;
    }

    setState(() => _uploadingOrgLogo = true);
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final uploadRes = await apiService.uploadOrgLogo(bytes, picked.name);
      final uploadedUrl = (uploadRes['org_logo_url'] ?? uploadRes['url'])?.toString();
      if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
        await authProvider.updateOrgInfo(orgLogoUrl: uploadedUrl);
      }
      await authProvider.refreshProfile();
      final newUrl = authProvider.user?.orgLogoUrl;
      if (newUrl != null && newUrl.isNotEmpty) {
        await CacheService.setJson(LaunchLogoOverlay.logoCacheKey(newUrl), base64Encode(bytes));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).settingsOrgLogoUpdated)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).applicationsActionFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingOrgLogo = false);
    }
  }

  Future<void> _removeOrgLogo() async {
    setState(() => _uploadingOrgLogo = true);
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final oldUrl = authProvider.user?.orgLogoUrl;
      final res = await apiService.delete('/organizations/me/logo');
      if (res.statusCode == 200) {
        if (oldUrl != null && oldUrl.isNotEmpty) {
          await CacheService.remove(LaunchLogoOverlay.logoCacheKey(oldUrl));
        }
        await authProvider.updateOrgInfo(clearOrgLogo: true);
        await authProvider.refreshProfile();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).settingsOrgLogoRemoved)),
          );
        }
      } else {
        throw Exception('Server returned ${res.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).applicationsActionFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingOrgLogo = false);
    }
  }

  Future<void> _saveOrgName() async {
    final l10n = AppLocalizations.of(context);
    final trimmed = _orgNameController.text.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsOrgNameEmpty)),
      );
      return;
    }

    setState(() => _savingOrgName = true);
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final res = await apiService.patch('/organizations/me/branding', {'name': trimmed});
      if (res.statusCode == 200) {
        _orgNameDirty = false;
        _lastSyncedOrgName = trimmed;
        await authProvider.updateOrgInfo(orgName: trimmed);
        await authProvider.refreshProfile();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.settingsOrgNameUpdated)),
          );
        }
      } else {
        throw Exception('Server returned ${res.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.applicationsActionFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingOrgName = false);
    }
  }

  Widget _buildOrgBranding(dynamic user) {
    final l10n = AppLocalizations.of(context);
    final hasLogo = user?.orgLogoUrl != null && user!.orgLogoUrl!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          decoration: BoxDecoration(
            color: AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: hasLogo
                    ? Image.network(
                        user.orgLogoUrl!,
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset('assets/images/logo.png', width: 96, height: 96, fit: BoxFit.cover),
                      )
                    : Image.asset('assets/images/logo.png', width: 96, height: 96, fit: BoxFit.cover),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Text(
                l10n.settingsOrgLogoTitle,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.settingsOrgLogoHint,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant)),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _uploadingOrgLogo ? null : _uploadOrgLogo,
                    icon: _uploadingOrgLogo
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.upload_rounded, size: 18),
                    label: Text(_uploadingOrgLogo ? l10n.settingsOrgLogoUploading : (hasLogo ? l10n.settingsOrgLogoChangeBtn : l10n.settingsOrgLogoUploadBtn)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (hasLogo) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _uploadingOrgLogo ? null : _removeOrgLogo,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppConstants.error),
                      label: Text(l10n.settingsOrgLogoRemoveBtn, style: const TextStyle(color: AppConstants.error)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppConstants.error),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          decoration: BoxDecoration(
            color: AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.settingsOrgNameTitle,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppConstants.onSurface)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _orgNameController,
                maxLength: 120,
                decoration: InputDecoration(
                  hintText: l10n.settingsOrgNameHint,
                  filled: true,
                  fillColor: AppConstants.surfaceContainerLow,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              ElevatedButton(
                onPressed: _savingOrgName ? null : _saveOrgName,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_savingOrgName ? l10n.commonSaving : l10n.settingsOrgSaveChanges, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
