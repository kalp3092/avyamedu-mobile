import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/api_service.dart';
import '../../widgets/language_toggle.dart';

class AddOrganizationScreen extends StatefulWidget {
  const AddOrganizationScreen({Key? key}) : super(key: key);

  @override
  State<AddOrganizationScreen> createState() => _AddOrganizationScreenState();
}

class _AddOrganizationScreenState extends State<AddOrganizationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();

  String _plan = 'standard';
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  void _generatePassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#\$%';
    final rng = Random.secure();
    final pass = List.generate(12, (_) => chars[rng.nextInt(chars.length)]).join();
    setState(() {
      _passwordCtrl.text = pass;
      _obscure = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/superadmin/organizations', {
        'name': _nameCtrl.text.trim(),
        'admin_email': _emailCtrl.text.trim(),
        'owner_name': _ownerCtrl.text.trim(),
        'contact_phone': _phoneCtrl.text.trim(),
        'admin_password': _passwordCtrl.text,
        'plan': _plan,
        'city': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'website_url': _websiteCtrl.text.trim(),
      });
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (res.statusCode == 201 || res.statusCode == 200) {
        Navigator.pop(context, true);
        return;
      }
      final body = jsonDecode(res.body);
      setState(() {
        _error = (body['detail'] ?? body['error'] ?? l10n.applicationsActionFailed).toString();
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).commonNetworkError;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(
          l10n.addOrgTitle,
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: AppConstants.primary),
        ),
        actions: const [LanguageToggle()],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          children: [
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppConstants.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppConstants.onErrorContainer)),
              ),
            _card([
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l10n.addOrgNameLabel),
                validator: (v) => (v == null || v.trim().length < 2) ? l10n.addOrgNameMinError : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _plan,
                decoration: InputDecoration(labelText: l10n.addOrgPlanLabel),
                items: [
                  DropdownMenuItem(value: 'standard', child: Text(l10n.addOrgPlanStandard)),
                  DropdownMenuItem(value: 'free', child: Text(l10n.addOrgPlanFree)),
                  DropdownMenuItem(value: 'enterprise', child: Text(l10n.addOrgPlanEnterprise)),
                ],
                onChanged: (v) => setState(() => _plan = v ?? 'standard'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ownerCtrl,
                decoration: InputDecoration(labelText: l10n.addOrgOwnerLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l10n.addOrgAdminEmailLabel),
                validator: (v) => (v == null || !v.contains('@')) ? l10n.applyEmailInvalid : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l10n.teacherStudentsPhone),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: l10n.addOrgAdminPasswordLabel,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.addOrgGeneratePassword,
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 20),
                        onPressed: _generatePassword,
                      ),
                      IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, size: 20),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ],
                  ),
                ),
                validator: (v) => (v == null || v.length < 8) ? l10n.applyPasswordShort : null,
              ),
            ]),
            const SizedBox(height: 12),
            _card([
              TextFormField(controller: _cityCtrl, decoration: InputDecoration(labelText: l10n.applyCity)),
              const SizedBox(height: 12),
              TextFormField(controller: _stateCtrl, decoration: InputDecoration(labelText: l10n.applyState)),
              const SizedBox(height: 12),
              TextFormField(controller: _websiteCtrl, decoration: InputDecoration(labelText: l10n.editOrgWebsiteLabel)),
            ]),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(l10n.addOrgCreateButton, style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35)),
      ),
      child: Column(children: children),
    );
  }
}
