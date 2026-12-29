import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../l10n/generated/app_localizations.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Text links under the Sign In button: ~30% less vertical space than the default 48px tap target.
  static final ButtonStyle _tightLinkStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;
  bool _rememberMe = true;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      _errorMessage = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.login(
      _emailController.text.trim(),
      _passwordController.text,
      rememberMe: _rememberMe,
    );

    if (success) {
      _navigateForRole(authProvider.user?.role);
    } else {
      if (authProvider.pendingProfiles.isNotEmpty) {
        _showProfileSelectionSheet(authProvider);
      } else {
        setState(() {
          _errorMessage = authProvider.lastError ?? AppLocalizations.of(context).authInvalidCredentials;
        });
      }
    }
  }

  void _navigateForRole(String? role) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    switch (role) {
      case 'student':
        Navigator.pushReplacementNamed(context, '/student/dashboard');
        break;
      case 'teacher':
        Navigator.pushReplacementNamed(context, '/teacher/dashboard');
        break;
      case 'admin':
        Navigator.pushReplacementNamed(context, '/admin/dashboard');
        break;
      case 'superadmin':
        Navigator.pushReplacementNamed(context, '/superadmin/dashboard');
        break;
      default:
        authProvider.logout();
        setState(() {
          _errorMessage = AppLocalizations.of(context).authUnsupportedRole;
        });
    }
  }

  void _showProfileSelectionSheet(AuthProvider authProvider) {
    final l10n = AppLocalizations.of(context);
    final profiles = List<Map<String, dynamic>>.from(authProvider.pendingProfiles);
    final hasNonStudent = profiles.any((p) => (p['role']?.toString() ?? 'student') != 'student');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl)),
          ),
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppConstants.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  hasNonStudent ? l10n.loginChooseRoleTitle : l10n.loginSelectStudentTitle,
                  style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  hasNonStudent
                      ? l10n.loginMultiRoleSubtitle
                      : l10n.loginMultiStudentSubtitle,
                  style: GoogleFonts.inter(fontSize: 13, color: AppConstants.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                ...profiles.map((p) {
                  final role = p['role']?.toString() ?? 'student';
                  final name = p['full_name'] ?? '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                  final roleLabel = role == 'admin'
                      ? l10n.settingsRoleAdmin
                      : role == 'teacher'
                          ? l10n.settingsRoleTeacher
                          : role == 'superadmin'
                              ? l10n.settingsRoleSuperadmin
                              : l10n.settingsRoleStudent;

                  String subtitle;
                  if (role == 'admin') {
                    subtitle = p['org_name']?.toString() ?? l10n.settingsRoleAdmin;
                  } else if (role == 'teacher') {
                    final subjects = (p['subjects'] as List?)?.join(', ') ?? '';
                    final classes = (p['assigned_classes'] as List?)?.join(', ') ?? '';
                    final parts = [subjects, classes].where((s) => s.isNotEmpty).toList();
                    subtitle = parts.isNotEmpty ? parts.join(' • ') : (p['org_name']?.toString() ?? l10n.settingsRoleTeacher);
                  } else {
                    final grade = p['grade']?.toString() ?? '';
                    final sec = p['section']?.toString() ?? '';
                    final roll = p['roll_number']?.toString() ?? '';
                    final classText = grade.isNotEmpty ? l10n.settingsClassLabel('$grade${sec.isNotEmpty ? '-$sec' : ''}') : l10n.settingsRoleStudent;
                    subtitle = roll.isNotEmpty ? '$classText • ${l10n.resultsRollLabel(roll)}' : classText;
                  }

                  final badgeBg = role == 'teacher' ? AppConstants.secondary.withValues(alpha: 0.12) : AppConstants.primaryContainer;
                  final badgeFg = role == 'teacher' ? AppConstants.secondary : AppConstants.onPrimaryContainer;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                      onTap: () async {
                        Navigator.pop(ctx);
                        setState(() => _errorMessage = null);
                        final s = await authProvider.login(
                          _emailController.text.trim(),
                          _passwordController.text,
                          rememberMe: _rememberMe,
                          userId: p['id']?.toString(),
                        );
                        if (s) {
                          _navigateForRole(authProvider.user?.role);
                        } else {
                          setState(() {
                            _errorMessage = authProvider.lastError ?? l10n.authLoginFailed;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppConstants.outlineVariant),
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: badgeBg,
                              child: role == 'admin'
                                  ? Icon(Icons.admin_panel_settings_rounded, size: 20, color: badgeFg)
                                  : role == 'teacher'
                                      ? Icon(Icons.school_rounded, size: 20, color: badgeFg)
                                      : Text(
                                          (p['first_name']?.toString().isNotEmpty == true)
                                              ? p['first_name'][0].toUpperCase()
                                              : 'S',
                                          style: TextStyle(fontWeight: FontWeight.bold, color: badgeFg),
                                        ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name.toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
                                        ),
                                      ),
                                      if (hasNonStudent) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: badgeBg,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            roleLabel,
                                            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: badgeFg),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 12, color: AppConstants.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 14, color: AppConstants.outline),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = Provider.of<AuthProvider>(context).isLoading;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppConstants.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Stylized App Logo Core
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Center(
                child: Text(
                  'Avyam Edu',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    textStyle: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppConstants.primary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  l10n.authTagline,
                  style: GoogleFonts.inter(
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg * 1.5),

              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.errorContainer,
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(color: AppConstants.error.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error, color: AppConstants.error, size: 20.0),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(
                              fontSize: 12,
                              color: AppConstants.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_errorMessage != null) const SizedBox(height: AppConstants.spaceMd),

              // Login Form
              Form(
                key: _formKey,
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24.0),
                    side: const BorderSide(color: AppConstants.outlineVariant, width: 0.5),
                  ),
                  color: AppConstants.surfaceContainerLowest,
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.authSignIn,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceMd),

                        // Identifier Input (email or phone)
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: l10n.authEmailOrPhone,
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n.authEmailOrPhoneRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppConstants.spaceMd),

                        // Password Input
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: l10n.authPassword,
                            prefixIcon: const Icon(Icons.lock_outlined),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.authPasswordRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppConstants.spaceSm),

                        // Remember me (keeps the session signed in for 30 days instead of the default 7)
                        Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _rememberMe,
                                onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                activeColor: AppConstants.primary,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => setState(() => _rememberMe = !_rememberMe),
                              child: Text(
                                l10n.authRememberMe,
                                style: GoogleFonts.inter(
                                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceMd),

                        // Login Button
                        ElevatedButton(
                          onPressed: isLoading ? null : _handleLogin,
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  l10n.authSignIn,
                                  style: GoogleFonts.inter(
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Center(
                          child: TextButton(
                            style: _tightLinkStyle,
                            onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
                            child: Text(
                              l10n.authForgotPassword,
                              style: GoogleFonts.inter(
                                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppConstants.primary),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l10n.authNoAccount,
                              style: GoogleFonts.inter(
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
                              ),
                            ),
                            TextButton(
                              style: _tightLinkStyle,
                              onPressed: () => Navigator.pushNamed(context, '/apply'),
                              child: Text(
                                l10n.authSignUpLink,
                                style: GoogleFonts.inter(
                                  textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppConstants.primary),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
