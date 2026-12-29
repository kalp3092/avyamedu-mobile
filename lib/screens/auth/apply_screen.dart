import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/privacy_policy_dialog.dart';
import '../../l10n/generated/app_localizations.dart';

// Public sign-up: an organization applies for access and waits for approval.
class ApplyScreen extends StatefulWidget {
  const ApplyScreen({Key? key}) : super(key: key);

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _org = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _agree = false;
  bool _agreeError = false;
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _done;

  late final TapGestureRecognizer _policyTap = TapGestureRecognizer()..onTap = () => showPrivacyPolicyDialog(context);

  @override
  void dispose() {
    _policyTap.dispose();
    for (final c in [_org, _owner, _phone, _email, _website, _address, _city, _state, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _error = null);
    final valid = _formKey.currentState!.validate();
    setState(() => _agreeError = !_agree);
    if (!valid || !_agree) return;

    setState(() => _loading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/auth/apply', {
        'org_name': _org.text.trim(),
        'owner_name': _owner.text.trim(),
        'owner_phone': _phone.text.trim(),
        'email': _email.text.trim(),
        'website_url': _website.text.trim(),
        'address': _address.text.trim(),
        'city': _city.text.trim(),
        'state': _state.text.trim(),
        'password': _password.text,
      });
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {}
      if (!mounted) return;
      if (res.statusCode == 201 || res.statusCode == 200) {
        setState(() {
          _done = body;
          _loading = false;
        });
        return;
      }
      setState(() {
        _error = (body['error'] ?? body['detail'] ?? body['message'])?.toString() ?? l10n.applyRequestFailedStatus(res.statusCode);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = l10n.applyNetworkError('$e');
        _loading = false;
      });
    }
  }

  // The sentence is one translated string with a {policy} slot, so word order stays correct
  // in every language; only the policy words themselves are tappable.
  Widget _agreeText(AppLocalizations l10n) {
    const marker = '\u0001';
    final parts = l10n.applyAgree(marker).split(marker);
    const base = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant, height: 1.4);
    return Text.rich(
      TextSpan(
        style: GoogleFonts.inter(textStyle: base),
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: l10n.applyPrivacyPolicyLink,
            style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
            recognizer: _policyTap,
          ),
          if (parts.length > 1) TextSpan(text: parts.sublist(1).join(marker)),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool required = true,
    TextInputType? type,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? extra,
    bool obscure = false,
    Widget? suffix,
  }) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        maxLines: obscure ? 1 : maxLines,
        maxLength: maxLength,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          counterText: '',
          suffixIcon: suffix,
        ),
        validator: (v) {
          final t = (v ?? '').trim();
          if (required && t.isEmpty) return l10n.applyRequired;
          return extra?.call(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.background,
        title: Text(
          l10n.applyTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),
      body: SafeArea(child: _done != null ? _buildDone(l10n) : _buildForm(l10n)),
    );
  }

  Widget _buildDone(AppLocalizations l10n) {
    final email = (_done?['email'] ?? _email.text.trim()).toString();
    final ref = _done?['reference']?.toString();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, size: 72, color: AppConstants.primary),
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              l10n.applySuccessTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              l10n.applySuccessBody(email),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppConstants.onSurfaceVariant, height: 1.5)),
            ),
            if (ref != null && ref.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spaceMd),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  l10n.applyReference(ref),
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppConstants.onSurface, letterSpacing: 1)),
                ),
              ),
            ],
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              l10n.applySuccessHint,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant, height: 1.5)),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.applyBackToSignIn, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
              child: Text(
                l10n.applySubtitle,
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant, height: 1.4)),
              ),
            ),
            _field(_org, l10n.applyOrgName, maxLength: 120),
            _field(_owner, l10n.applyOwnerName, maxLength: 100),
            _field(_phone, l10n.applyPhone, type: TextInputType.phone, maxLength: 20),
            _field(
              _email,
              l10n.applyEmail,
              type: TextInputType.emailAddress,
              maxLength: 150,
              extra: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch((v ?? '').trim()) ? null : l10n.applyEmailInvalid,
            ),
            _field(_website, l10n.applyWebsiteOptional, required: false, type: TextInputType.url, maxLength: 200),
            _field(_address, l10n.applyAddress, maxLines: 2, maxLength: 300),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _field(_city, l10n.applyCity, maxLength: 80)),
                const SizedBox(width: AppConstants.spaceSm),
                Expanded(child: _field(_state, l10n.applyState, maxLength: 80)),
              ],
            ),
            _field(
              _password,
              l10n.applyPassword,
              obscure: _obscure,
              maxLength: 100,
              extra: (v) => (v ?? '').length < 8 ? l10n.applyPasswordShort : null,
              suffix: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            _field(
              _confirm,
              l10n.applyConfirmPassword,
              obscure: _obscure,
              maxLength: 100,
              extra: (v) => v != _password.text ? l10n.applyPasswordMismatch : null,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _agree,
                  activeColor: AppConstants.primary,
                  onChanged: (v) => setState(() {
                    _agree = v ?? false;
                    _agreeError = false;
                  }),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _agreeText(l10n),
                  ),
                ),
              ],
            ),
            if (_agreeError)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: Text(l10n.applyAgreeRequired, style: const TextStyle(color: AppConstants.error, fontSize: 12)),
              ),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(
                  color: AppConstants.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(_error!, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onErrorContainer, fontWeight: FontWeight.w600))),
              ),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(l10n.applySubmit, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  '${l10n.applyHaveAccount} ${l10n.authSignIn}',
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppConstants.primary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
