import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

// Superadmin: organizations that signed up and are waiting for approval.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({Key? key}) : super(key: key);

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

String _fmtDate(BuildContext context, dynamic raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '');
  if (d == null) return '—';
  return DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(d.toLocal());
}

Color _statusColor(String s) {
  switch (s) {
    case 'active':
      return AppConstants.emerald;
    case 'rejected':
      return AppConstants.error;
    case 'suspended':
      return AppConstants.outline;
    default:
      return AppConstants.amber;
  }
}

String _statusLabel(AppLocalizations l10n, String s) {
  switch (s) {
    case 'active':
      return l10n.applicationsApproved;
    case 'rejected':
      return l10n.applicationsDeclined;
    case 'suspended':
      return l10n.orgsStatusSuspended;
    default:
      return l10n.applicationsPending;
  }
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  String _tab = 'pending'; // pending | active | rejected
  List<dynamic> _orgs = [];
  Map<String, dynamic> _counts = {};
  bool _loading = true;
  String? _error;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/superadmin/organizations', params: {'status': _tab});
      if (!mounted) return;
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _orgs = (body['organizations'] as List?) ?? [];
          _counts = Map<String, dynamic>.from((body['counts'] as Map?) ?? {});
          _loading = false;
        });
        return;
      }
      setState(() {
        _error = AppLocalizations.of(context).applicationsLoadFailed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).applicationsLoadFailed;
        _loading = false;
      });
    }
  }

  Future<void> _open(Map org) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApplicationSheet(org: Map<String, dynamic>.from(org)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _search.text.trim().toLowerCase();
    final visible = _orgs.where((o) {
      if (q.isEmpty) return true;
      return ['name', 'owner_name', 'contact_email', 'admin_email', 'city', 'state']
          .any((k) => (o[k]?.toString().toLowerCase() ?? '').contains(q));
    }).toList();

    Widget tab(String key, String label, String countKey) {
      final selected = _tab == key;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text('$label (${_counts[countKey] ?? 0})'),
          selected: selected,
          selectedColor: AppConstants.primary,
          labelStyle: GoogleFonts.inter(
            textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: selected ? Colors.white : AppConstants.onSurfaceVariant),
          ),
          onSelected: (_) {
            if (_tab == key) return;
            setState(() => _tab = key);
            _load();
          },
        ),
      );
    }

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.applications),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(
          l10n.applicationsTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, AppConstants.spaceMd, AppConstants.spaceMd, AppConstants.spaceSm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  tab('pending', l10n.applicationsPending, 'pending'),
                  tab('active', l10n.applicationsApproved, 'approved'),
                  tab('rejected', l10n.applicationsDeclined, 'rejected'),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: l10n.applicationsSearchHint, prefixIcon: const Icon(Icons.search), isDense: true),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                : _error != null
                    ? Center(child: Text(_error!, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.error)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: AppConstants.primary,
                        child: visible.isEmpty
                            ? ListView(children: [
                                Padding(
                                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                                  child: Center(child: Text(l10n.applicationsEmpty, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                                ),
                              ])
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceLg),
                                itemCount: visible.length,
                                itemBuilder: (context, i) {
                                  final o = visible[i] as Map;
                                  final status = o['status']?.toString() ?? '';
                                  final color = _statusColor(status);
                                  final email = (o['contact_email'] ?? o['admin_email'] ?? '').toString();
                                  final place = [o['city'], o['state']].where((v) => v != null && v.toString().isNotEmpty).join(', ');
                                  return GestureDetector(
                                    onTap: () => _open(o),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                                      decoration: BoxDecoration(
                                        color: AppConstants.surfaceContainerLowest,
                                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                                        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(o['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                                                const SizedBox(height: 2),
                                                Text('${o['owner_name'] ?? '—'} • $email', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                                const SizedBox(height: 2),
                                                Text('${place.isEmpty ? '—' : place} • ${l10n.applicationsApplied(_fmtDate(context, o['verification_submitted_at'] ?? o['created_at']))}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                                            child: Text(_statusLabel(l10n, status), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationSheet extends StatefulWidget {
  final Map<String, dynamic> org;
  const _ApplicationSheet({required this.org});

  @override
  State<_ApplicationSheet> createState() => _ApplicationSheetState();
}

class _ApplicationSheetState extends State<_ApplicationSheet> {
  bool _declining = false;
  bool _busy = false;
  String? _error;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.applicationsApproveConfirm(widget.org['name']?.toString() ?? '')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.applicationsApprove)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _send('approve', {});
  }

  Future<void> _decline() async {
    final l10n = AppLocalizations.of(context);
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = l10n.applicationsReasonRequired);
      return;
    }
    await _send('reject', {'reason': _reason.text.trim()});
  }

  Future<void> _send(String action, Map<String, dynamic> body) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/superadmin/organizations/${widget.org['id']}/$action', body);
      if (!mounted) return;
      if (res.statusCode == 200) {
        Navigator.pop(context, true);
        return;
      }
      setState(() {
        _error = AppLocalizations.of(context).applicationsActionFailed;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).applicationsActionFailed;
        _busy = false;
      });
    }
  }

  Widget _row(String label, String? value, {bool link = false}) {
    final v = (value == null || value.isEmpty) ? '—' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant)))),
          Expanded(
            child: GestureDetector(
              onTap: link && v != '—' ? () => launchUrl(Uri.parse(v), mode: LaunchMode.externalApplication) : null,
              child: Text(v, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: link && v != '—' ? AppConstants.primary : AppConstants.onSurface))),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final o = widget.org;
    final status = o['status']?.toString() ?? '';
    final canAct = status == 'pending_verification' || status == 'under_review' || status == 'rejected';
    final color = _statusColor(status);
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final id = o['id']?.toString() ?? '';
    final ref = id.length >= 8 ? id.substring(id.length - 8).toUpperCase() : id.toUpperCase();

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
      decoration: const BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + (keyboard > 0 ? keyboard : bottomSafe)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
            Row(
              children: [
                Expanded(child: Text(o['name']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppConstants.onSurface)))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(_statusLabel(l10n, status), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _row(l10n.applicationsOwner, o['owner_name']?.toString()),
            _row(l10n.applyEmail, (o['contact_email'] ?? o['admin_email'])?.toString()),
            _row(l10n.applyPhone, (o['owner_phone'] ?? o['contact_phone'])?.toString()),
            _row(l10n.applicationsWebsite, o['website_url']?.toString(), link: true),
            _row(l10n.applyAddress, o['address']?.toString()),
            _row(l10n.applicationsCityState, [o['city'], o['state']].where((v) => v != null && v.toString().isNotEmpty).join(', ')),
            _row(l10n.applicationsAppliedOn, _fmtDate(context, o['verification_submitted_at'] ?? o['created_at'])),
            _row(l10n.applicationsReference, ref),
            if (status == 'rejected') _row(l10n.applicationsDeclineReasonLabel, o['rejection_reason']?.toString()),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppConstants.errorContainer, borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onErrorContainer))),
              ),
            const SizedBox(height: 14),
            if (canAct && !_declining)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => setState(() {
                        _declining = true;
                        _error = null;
                      }),
                      style: OutlinedButton.styleFrom(foregroundColor: AppConstants.error, side: const BorderSide(color: AppConstants.error)),
                      child: Text(l10n.applicationsDecline),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _busy ? null : _approve,
                      child: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(status == 'rejected' ? l10n.applicationsApproveAnyway : l10n.applicationsApprove),
                    ),
                  ),
                ],
              ),
            if (canAct && _declining) ...[
              TextField(
                controller: _reason,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.applicationsDeclineReason),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => setState(() {
                        _declining = false;
                        _error = null;
                      }),
                      child: Text(l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _busy ? null : _decline,
                      style: ElevatedButton.styleFrom(backgroundColor: AppConstants.error),
                      child: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(l10n.applicationsConfirmDecline),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
