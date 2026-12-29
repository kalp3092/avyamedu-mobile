import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/api_service.dart';
import '../../widgets/language_toggle.dart';

class EditOrganizationScreen extends StatefulWidget {
  final Map<String, dynamic> org;
  final List<Map<String, dynamic>> admins;

  const EditOrganizationScreen({
    super.key,
    required this.org,
    this.admins = const [],
  });

  @override
  State<EditOrganizationScreen> createState() => _EditOrganizationScreenState();
}

class _EditOrganizationScreenState extends State<EditOrganizationScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _ownerNameCtrl;
  late final TextEditingController _ownerPhoneCtrl;
  late final TextEditingController _contactEmailCtrl;
  late final TextEditingController _contactPhoneCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  final _adminPasswordCtrl = TextEditingController();

  late String _selectedPlan;
  late String _initialPlan;
  String? _selectedAdminId;

  bool _obscurePassword = true;
  bool _saving = false;
  String? _serverError;

  static const _plans = [
    ('free', 'Free'),
    ('standard', 'Standard'),
    ('enterprise', 'Enterprise'),
  ];

  @override
  void initState() {
    super.initState();
    final o = widget.org;
    _nameCtrl = TextEditingController(text: o['name']?.toString() ?? '');
    _ownerNameCtrl = TextEditingController(text: o['owner_name']?.toString() ?? '');
    _ownerPhoneCtrl = TextEditingController(text: o['owner_phone']?.toString() ?? '');
    _contactEmailCtrl = TextEditingController(text: o['contact_email']?.toString() ?? '');
    _contactPhoneCtrl = TextEditingController(text: o['contact_phone']?.toString() ?? '');
    _websiteCtrl = TextEditingController(text: o['website_url']?.toString() ?? '');
    _addressCtrl = TextEditingController(text: o['address']?.toString() ?? '');
    _cityCtrl = TextEditingController(text: o['city']?.toString() ?? '');
    _stateCtrl = TextEditingController(text: o['state']?.toString() ?? '');

    final rawPlan = (o['plan']?.toString() ?? 'free').toLowerCase();
    _initialPlan = _plans.any((p) => p.$1 == rawPlan) ? rawPlan : 'free';
    _selectedPlan = _initialPlan;

    if (widget.admins.isNotEmpty) {
      _selectedAdminId = widget.admins.first['id']?.toString();
    } else if (o['admin_id'] != null) {
      _selectedAdminId = o['admin_id']?.toString();
    }

    for (final c in _allControllers) {
      c.addListener(_onFieldChanged);
    }
  }

  List<TextEditingController> get _allControllers => [
        _nameCtrl,
        _ownerNameCtrl,
        _ownerPhoneCtrl,
        _contactEmailCtrl,
        _contactPhoneCtrl,
        _websiteCtrl,
        _addressCtrl,
        _cityCtrl,
        _stateCtrl,
        _adminPasswordCtrl,
      ];

  void _onFieldChanged() {
    if (mounted) {
      setState(() {
        if (_serverError != null) _serverError = null;
      });
    }
  }

  @override
  void dispose() {
    for (final c in _allControllers) {
      c.removeListener(_onFieldChanged);
      c.dispose();
    }
    super.dispose();
  }

  bool get _hasChanges {
    final o = widget.org;
    bool diff(TextEditingController c, String key) => c.text.trim() != (o[key]?.toString() ?? '');
    return diff(_nameCtrl, 'name') ||
        diff(_ownerNameCtrl, 'owner_name') ||
        diff(_ownerPhoneCtrl, 'owner_phone') ||
        diff(_contactEmailCtrl, 'contact_email') ||
        diff(_contactPhoneCtrl, 'contact_phone') ||
        diff(_websiteCtrl, 'website_url') ||
        diff(_addressCtrl, 'address') ||
        diff(_cityCtrl, 'city') ||
        diff(_stateCtrl, 'state') ||
        _selectedPlan != _initialPlan ||
        _adminPasswordCtrl.text.isNotEmpty;
  }

  void _resetForm() {
    final o = widget.org;
    _nameCtrl.text = o['name']?.toString() ?? '';
    _ownerNameCtrl.text = o['owner_name']?.toString() ?? '';
    _ownerPhoneCtrl.text = o['owner_phone']?.toString() ?? '';
    _contactEmailCtrl.text = o['contact_email']?.toString() ?? '';
    _contactPhoneCtrl.text = o['contact_phone']?.toString() ?? '';
    _websiteCtrl.text = o['website_url']?.toString() ?? '';
    _addressCtrl.text = o['address']?.toString() ?? '';
    _cityCtrl.text = o['city']?.toString() ?? '';
    _stateCtrl.text = o['state']?.toString() ?? '';
    _adminPasswordCtrl.clear();
    setState(() {
      _selectedPlan = _initialPlan;
      _serverError = null;
    });
  }

  void _generatePassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789@#\$%';
    final rand = Random.secure();
    final generated = List.generate(12, (_) => chars[rand.nextInt(chars.length)]).join();
    setState(() {
      _adminPasswordCtrl.text = generated;
      _obscurePassword = false;
    });
  }

  Future<void> _copyPassword() async {
    if (_adminPasswordCtrl.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _adminPasswordCtrl.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).editOrgPasswordCopied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<bool> _confirmDiscard() async {
    if (!_hasChanges || _saving) return true;
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          l10n.editOrgDiscardTitle,
          style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 17, color: AppConstants.onSurface),
        ),
        content: Text(
          l10n.editOrgDiscardBody,
          style: GoogleFonts.inter(fontSize: 13.5, height: 1.45, color: AppConstants.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.editOrgKeepEditing, style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppConstants.onSurface)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.editOrgDiscard, style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppConstants.error)),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final o = widget.org;
    final body = <String, dynamic>{};

    void putIfChanged(TextEditingController c, String key) {
      final v = c.text.trim();
      if (v != (o[key]?.toString() ?? '')) {
        body[key] = v;
      }
    }

    putIfChanged(_nameCtrl, 'name');
    putIfChanged(_ownerNameCtrl, 'owner_name');
    putIfChanged(_ownerPhoneCtrl, 'owner_phone');
    putIfChanged(_contactEmailCtrl, 'contact_email');
    putIfChanged(_contactPhoneCtrl, 'contact_phone');
    putIfChanged(_websiteCtrl, 'website_url');
    putIfChanged(_addressCtrl, 'address');
    putIfChanged(_cityCtrl, 'city');
    putIfChanged(_stateCtrl, 'state');

    if (_selectedPlan != _initialPlan) {
      body['plan'] = _selectedPlan;
    }
    if (_adminPasswordCtrl.text.isNotEmpty) {
      body['admin_password'] = _adminPasswordCtrl.text;
      if (_selectedAdminId != null && _selectedAdminId!.isNotEmpty) {
        body['admin_id'] = _selectedAdminId;
      }
    }

    if (body.isEmpty) {
      Navigator.pop(context, false);
      return;
    }

    setState(() {
      _saving = true;
      _serverError = null;
    });

    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.put('/superadmin/organizations/${o['id']}', body);
      if (!mounted) return;

      if (res.statusCode == 200) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _adminPasswordCtrl.text.isNotEmpty
                  ? l10n.editOrgAndPasswordUpdated
                  : l10n.editOrgUpdated,
            ),
          ),
        );
        Navigator.pop(context, true);
        return;
      }

      String msg = AppLocalizations.of(context).applicationsActionFailed;
      try {
        final decoded = jsonDecode(res.body);
        msg = (decoded['detail'] ?? decoded['error'] ?? msg).toString();
      } catch (_) {}
      setState(() {
        _serverError = msg;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _serverError = AppLocalizations.of(context).commonNetworkError;
        _saving = false;
      });
    }
  }

  String? get _activeAdminDisplay {
    if (widget.admins.isNotEmpty) {
      final found = widget.admins.firstWhere(
        (a) => a['id']?.toString() == _selectedAdminId,
        orElse: () => widget.admins.first,
      );
      final name = found['full_name']?.toString() ?? '';
      final email = found['email']?.toString() ?? '';
      if (name.isNotEmpty && email.isNotEmpty && name != email) {
        return '$name ($email)';
      }
      return email.isNotEmpty ? email : name;
    }
    final fallbackEmail = widget.org['admin_email']?.toString() ?? widget.org['contact_email']?.toString() ?? '';
    return fallbackEmail.isNotEmpty ? fallbackEmail : null;
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    String? helper,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppConstants.onSurfaceVariant,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13.5,
        color: AppConstants.outline,
      ),
      helperStyle: GoogleFonts.inter(
        fontSize: 11.5,
        color: AppConstants.onSurfaceVariant,
      ),
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 19, color: AppConstants.onSurfaceVariant) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppConstants.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppConstants.outlineVariant.withValues(alpha: 0.7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppConstants.outlineVariant.withValues(alpha: 0.7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppConstants.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppConstants.error, width: 1.3),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppConstants.error, width: 1.6),
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppConstants.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppConstants.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildPlanSelector(AppLocalizations l10n) {
    final planLabels = {
      'free': l10n.addOrgPlanFree,
      'standard': l10n.addOrgPlanStandard,
      'enterprise': l10n.addOrgPlanEnterprise,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.editOrgSubscriptionPlan,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppConstants.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _plans.map((p) {
            final value = p.$1;
            final label = planLabels[value] ?? p.$2;
            final selected = _selectedPlan == value;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: value == 'enterprise' ? 0 : 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedPlan = value),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppConstants.primary.withValues(alpha: 0.1)
                          : AppConstants.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppConstants.primary : AppConstants.outlineVariant,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (selected) ...[
                          const Icon(Icons.check_circle_rounded, size: 15, color: AppConstants.primary),
                          const SizedBox(width: 5),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected ? AppConstants.onPrimaryContainer : AppConstants.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final orgName = widget.org['name']?.toString() ?? l10n.orgsTitle;
    final adminLabel = _activeAdminDisplay;

    return PopScope(
      canPop: !_hasChanges || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _confirmDiscard();
        if (shouldPop && context.mounted) {
          Navigator.pop(context, false);
        }
      },
      child: Scaffold(
        backgroundColor: AppConstants.background,
        appBar: AppBar(
          backgroundColor: AppConstants.surfaceContainerLowest,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppConstants.onSurface),
            onPressed: () async {
              if (await _confirmDiscard() && context.mounted) {
                Navigator.pop(context, false);
              }
            },
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.editOrgTitle,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppConstants.onSurface,
                ),
              ),
              Text(
                orgName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppConstants.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            if (_hasChanges && !_saving)
              TextButton(
                onPressed: _resetForm,
                child: Text(
                  l10n.editOrgReset,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.onSurfaceVariant,
                  ),
                ),
              ),
            const LanguageToggle(),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppConstants.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_serverError != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppConstants.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppConstants.error.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppConstants.onErrorContainer, size: 19),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _serverError!,
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppConstants.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // 1. Organization Profile
                      _sectionCard(
                        icon: Icons.apartment_rounded,
                        iconColor: AppConstants.primary,
                        title: l10n.editOrgProfileSection,
                        subtitle: l10n.editOrgProfileSubtitle,
                        children: [
                          TextFormField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.addOrgNameLabel,
                              hint: l10n.editOrgNameHint,
                              prefixIcon: Icons.business_rounded,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return l10n.editOrgNameRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildPlanSelector(l10n),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _websiteCtrl,
                            keyboardType: TextInputType.url,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgWebsiteLabel,
                              hint: 'https://school.edu',
                              prefixIcon: Icons.language_rounded,
                            ),
                          ),
                        ],
                      ),

                      // 2. Owner & Contact
                      _sectionCard(
                        icon: Icons.contact_mail_rounded,
                        iconColor: AppConstants.secondary,
                        title: l10n.editOrgOwnerSection,
                        subtitle: l10n.editOrgOwnerSubtitle,
                        children: [
                          TextFormField(
                            controller: _ownerNameCtrl,
                            textCapitalization: TextCapitalization.words,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgOwnerNameLabel,
                              hint: l10n.editOrgOwnerNameLabel,
                              prefixIcon: Icons.person_outline_rounded,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _ownerPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgOwnerPhoneLabel,
                              hint: '+91 98765 43210',
                              prefixIcon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _contactEmailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgContactEmailLabel,
                              hint: 'office@school.edu',
                              prefixIcon: Icons.mail_outline_rounded,
                            ),
                            validator: (v) {
                              final trimmed = v?.trim() ?? '';
                              if (trimmed.isNotEmpty && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(trimmed)) {
                                return l10n.applyEmailInvalid;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _contactPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgContactPhoneLabel,
                              hint: l10n.editOrgContactPhoneLabel,
                              prefixIcon: Icons.call_outlined,
                            ),
                          ),
                        ],
                      ),

                      // 3. Location
                      _sectionCard(
                        icon: Icons.location_on_rounded,
                        iconColor: AppConstants.amber,
                        title: l10n.editOrgLocationSection,
                        subtitle: l10n.editOrgLocationSubtitle,
                        children: [
                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            minLines: 1,
                            textCapitalization: TextCapitalization.sentences,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgStreetAddressLabel,
                              hint: l10n.editOrgStreetAddressHint,
                              prefixIcon: Icons.home_work_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _cityCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                                  decoration: _fieldDecoration(
                                    label: l10n.applyCity,
                                    hint: l10n.applyCity,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _stateCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppConstants.onSurface),
                                  decoration: _fieldDecoration(
                                    label: l10n.applyState,
                                    hint: l10n.applyState,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // 4. Admin Access & Security
                      _sectionCard(
                        icon: Icons.admin_panel_settings_rounded,
                        iconColor: AppConstants.primary,
                        title: l10n.editOrgAdminSection,
                        subtitle: l10n.editOrgAdminSubtitle,
                        children: [
                          if (widget.admins.length > 1) ...[
                            DropdownButtonFormField<String>(
                              initialValue: _selectedAdminId,
                              decoration: _fieldDecoration(
                                label: l10n.editOrgAdminAccountLabel,
                                prefixIcon: Icons.shield_outlined,
                              ),
                              items: widget.admins.map((a) {
                                final id = a['id']?.toString() ?? '';
                                final email = a['email']?.toString() ?? '';
                                final name = a['full_name']?.toString() ?? email;
                                return DropdownMenuItem(
                                  value: id,
                                  child: Text(
                                    name != email && name.isNotEmpty ? '$name ($email)' : email,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedAdminId = v),
                            ),
                            const SizedBox(height: 14),
                          ] else if (adminLabel != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: AppConstants.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppConstants.outlineVariant.withValues(alpha: 0.7)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.shield_outlined, size: 17, color: AppConstants.primary),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      adminLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppConstants.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          TextFormField(
                            controller: _adminPasswordCtrl,
                            obscureText: _obscurePassword,
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppConstants.onSurface),
                            decoration: _fieldDecoration(
                              label: l10n.editOrgNewAdminPasswordLabel,
                              hint: l10n.applyPasswordShort,
                              helper: l10n.editOrgPasswordHelper,
                              prefixIcon: Icons.lock_outline_rounded,
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_adminPasswordCtrl.text.isNotEmpty)
                                    IconButton(
                                      tooltip: l10n.editOrgCopyPassword,
                                      icon: const Icon(Icons.copy_rounded, size: 18, color: AppConstants.onSurfaceVariant),
                                      onPressed: _copyPassword,
                                    ),
                                  IconButton(
                                    tooltip: _obscurePassword ? l10n.settingsShowPassword : l10n.settingsHidePassword,
                                    icon: Icon(
                                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                      size: 19,
                                      color: AppConstants.onSurfaceVariant,
                                    ),
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  ),
                                ],
                              ),
                            ),
                            validator: (v) {
                              if (v != null && v.isNotEmpty && v.length < 8) {
                                return l10n.applyPasswordShort;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: _generatePassword,
                              style: TextButton.styleFrom(
                                foregroundColor: AppConstants.onPrimaryContainer,
                                backgroundColor: AppConstants.primaryContainer.withValues(alpha: 0.55),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                              label: Text(
                                l10n.editOrgGenerateStrongPassword,
                                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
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

            // Sticky Bottom Action Bar
            Container(
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                border: Border(
                  top: BorderSide(color: AppConstants.outlineVariant.withValues(alpha: 0.8)),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () async {
                                if (await _confirmDiscard() && context.mounted) {
                                  Navigator.pop(context, false);
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppConstants.onSurface,
                          side: BorderSide(color: AppConstants.outline.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          l10n.commonCancel,
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: ElevatedButton(
                        onPressed: (_hasChanges && !_saving) ? _save : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppConstants.primary,
                          disabledBackgroundColor: AppConstants.outlineVariant,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: AppConstants.onSurfaceVariant,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              )
                            : Text(
                                l10n.settingsOrgSaveChanges,
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
