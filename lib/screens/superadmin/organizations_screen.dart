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
import 'edit_organization_screen.dart';
import 'add_organization_screen.dart';

String _date(BuildContext context, dynamic raw) {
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
    case 'paused':
      return AppConstants.secondary;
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
    case 'paused':
      return l10n.orgsStatusPaused;
    default:
      return l10n.applicationsPending;
  }
}

int _n(dynamic v) => (v as num?)?.toInt() ?? 0;

// Superadmin: every organisation with its live student / teacher / class / admin counts.
class OrganizationsScreen extends StatefulWidget {
  const OrganizationsScreen({Key? key}) : super(key: key);

  @override
  State<OrganizationsScreen> createState() => _OrganizationsScreenState();
}

class _OrganizationsScreenState extends State<OrganizationsScreen> {
  List<dynamic> _orgs = [];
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
      final res = await api.get('/superadmin/organizations');
      if (!mounted) return;
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _orgs = (body['organizations'] as List?) ?? [];
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _error = AppLocalizations.of(context).orgsLoadFailed;
      _loading = false;
    });
  }

  Widget _stat(String label, int value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color))),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _search.text.trim().toLowerCase();
    final visible = _orgs.where((o) {
      if (q.isEmpty) return true;
      return ['name', 'contact_email', 'admin_email', 'owner_name', 'city'].any((k) => (o[k]?.toString().toLowerCase() ?? '').contains(q));
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppConstants.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_business_rounded),
        label: Text(l10n.orgsAddOrg, style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddOrganizationScreen()),
          );
          if (created == true && mounted) _load();
        },
      ),
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.orgsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: l10n.orgsSearchHint, prefixIcon: const Icon(Icons.search), isDense: true),
            ),
          ),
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
                                  child: Center(child: Text(l10n.orgsEmpty, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                                ),
                              ])
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceLg),
                                itemCount: visible.length,
                                itemBuilder: (context, i) {
                                  final o = visible[i] as Map;
                                  final status = o['status']?.toString() ?? '';
                                  final color = _statusColor(status);
                                  return GestureDetector(
                                    onTap: () async {
                                      await Navigator.push(context, MaterialPageRoute(builder: (_) => OrganizationDetailScreen(orgId: o['id'].toString(), name: o['name']?.toString() ?? '')));
                                      if (mounted) _load();
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                                      decoration: BoxDecoration(
                                        color: AppConstants.surfaceContainerLowest,
                                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                                        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                                      ),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(12)),
                                                child: const Icon(Icons.apartment_rounded, color: AppConstants.primary),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(o['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                                                    Text((o['contact_email'] ?? o['admin_email'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                                                child: Text(_statusLabel(l10n, status), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                                              ),
                                              PopupMenuButton<String>(
                                                onSelected: (v) async {
                                                  final changed = v == 'pause'
                                                      ? await _OrgActions.pauseOrResume(context, o)
                                                      : v == 'edit'
                                                          ? await _OrgActions.edit(context, o)
                                                          : await _OrgActions.delete(context, o);
                                                  if (changed) _load();
                                                },
                                                itemBuilder: (_) => [
                                                  PopupMenuItem(value: 'pause', child: Text(status == 'paused' ? l10n.orgsResumeButton : l10n.orgsPauseButton)),
                                                  PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                                                  PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                                                ],
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              _stat(l10n.orgStudents, _n(o['students_count']), AppConstants.emerald),
                                              _stat(l10n.orgTeachers, _n(o['teachers_count']), AppConstants.secondary),
                                              _stat(l10n.orgClasses, _n(o['classes_count']), AppConstants.amber),
                                              _stat(l10n.orgAdmins, _n(o['admins_count']), AppConstants.primary),
                                            ],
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

// One organisation: its totals and all of its details.
class OrganizationDetailScreen extends StatefulWidget {
  final String orgId;
  final String name;
  const OrganizationDetailScreen({Key? key, required this.orgId, required this.name}) : super(key: key);

  @override
  State<OrganizationDetailScreen> createState() => _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/superadmin/organizations/${widget.orgId}');
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() {
          _data = jsonDecode(res.body) as Map<String, dynamic>;
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _failed = true;
      _loading = false;
    });
  }

  Future<void> _run(Future<bool> action) async {
    final changed = await action;
    if (changed && mounted) {
      await _load();
    }
  }

  Widget _bigStat(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$value', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String? value, {bool link = false}) {
    final v = (value == null || value.isEmpty) ? '—' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 104, child: Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant)))),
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
    final org = (_data?['organization'] as Map?)?.cast<String, dynamic>() ?? {};
    final stats = (_data?['stats'] as Map?)?.cast<String, dynamic>() ?? {};
    final admins = ((_data?['admins'] as List?) ?? []).cast<Map<String, dynamic>>();
    final status = org['status']?.toString() ?? '';
    final color = _statusColor(status);
    final place = [org['city'], org['state']].where((v) => v != null && v.toString().isNotEmpty).join(', ');

    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : _failed
              ? Center(child: Text(l10n.orgsLoadFailed, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.error)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppConstants.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(org['name']?.toString() ?? widget.name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppConstants.onSurface)))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                            child: Text(_statusLabel(l10n, status), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          if (status == 'active' || status == 'paused')
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _run(_OrgActions.pauseOrResume(context, org)),
                                icon: Icon(status == 'paused' ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 18),
                                label: Text(status == 'paused' ? l10n.orgsResumeButton : l10n.orgsPauseButton),
                              ),
                            ),
                          if (status == 'active' || status == 'paused') const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _run(_OrgActions.edit(context, org, admins: admins)),
                              icon: const Icon(Icons.edit_rounded, size: 18),
                              label: Text(l10n.commonEdit),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: AppConstants.error, side: const BorderSide(color: AppConstants.error)),
                              onPressed: () async {
                                final deleted = await _OrgActions.delete(context, org);
                                if (deleted && mounted) Navigator.pop(context, true);
                              },
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              label: Text(l10n.commonDelete),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: AppConstants.spaceSm,
                        crossAxisSpacing: AppConstants.spaceSm,
                        childAspectRatio: 2.3,
                        children: [
                          _bigStat(l10n.orgStudents, _n(stats['students']), Icons.school_rounded, AppConstants.emerald),
                          _bigStat(l10n.orgTeachers, _n(stats['teachers']), Icons.badge_rounded, AppConstants.secondary),
                          _bigStat(l10n.orgClasses, _n(stats['classes']), Icons.class_rounded, AppConstants.amber),
                          _bigStat(l10n.orgAdmins, _n(stats['admins']), Icons.shield_rounded, AppConstants.primary),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      Text(l10n.orgDetailsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd, vertical: AppConstants.spaceSm),
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            _row(l10n.applicationsOwner, org['owner_name']?.toString()),
                            _row(l10n.applyEmail, org['contact_email']?.toString()),
                            _row(l10n.applyPhone, (org['owner_phone'] ?? org['contact_phone'])?.toString()),
                            _row(l10n.applicationsWebsite, org['website_url']?.toString(), link: true),
                            _row(l10n.applyAddress, org['address']?.toString()),
                            _row(l10n.applicationsCityState, place),
                            _row(l10n.orgPlan, org['plan']?.toString()),
                            _row(l10n.orgCreated, _date(context, org['created_at'])),
                            _row(l10n.applicationsReference, (org['id']?.toString() ?? '').length >= 8 ? org['id'].toString().substring(org['id'].toString().length - 8).toUpperCase() : org['id']?.toString()),
                            if (status == 'rejected') _row(l10n.applicationsDeclineReasonLabel, org['rejection_reason']?.toString()),
                            if (status == 'paused') _row(l10n.orgsPausedUntilLabel, _date(context, org['paused_until'])),
                            if (status == 'paused' && (org['pause_reason']?.toString() ?? '').isNotEmpty) _row(l10n.orgsPauseReasonLabel, org['pause_reason']?.toString()),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      Text(l10n.orgAdminsHeading, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                      const SizedBox(height: 6),
                      if (admins.isEmpty)
                        Text(l10n.orgNoAdmins, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant)))
                      else
                        ...admins.map((a) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(AppConstants.spaceMd),
                              decoration: BoxDecoration(
                                color: AppConstants.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                                border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.shield_outlined, color: AppConstants.primary, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(a['full_name']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
                                        Text('${a['email'] ?? ''}${(a['phone'] ?? '').toString().isNotEmpty ? ' • ${a['phone']}' : ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                      ],
                                    ),
                                  ),
                                  if (a['is_active'] != true)
                                    Text(l10n.orgInactive, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppConstants.error))),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
    );
  }
}

// Superadmin actions on an organisation. Each returns true when something changed on the server.
class _OrgActions {
  static void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  static String _err(BuildContext context, dynamic res) {
    final fallback = AppLocalizations.of(context).commonRequestFailed;
    try {
      final b = jsonDecode(res.body);
      return (b['detail'] ?? b['error'] ?? fallback).toString();
    } catch (_) {
      return fallback;
    }
  }

  static Future<bool> pauseOrResume(BuildContext context, Map org) async {
    final l10n = AppLocalizations.of(context);
    final api = Provider.of<ApiService>(context, listen: false);
    final id = org['id'].toString();
    try {
      if (org['status']?.toString() == 'paused') {
        final res = await api.post('/superadmin/organizations/$id/resume', {});
        if (!context.mounted) return false;
        if (res.statusCode == 200) {
          _toast(context, l10n.orgsResumedToast);
          return true;
        }
        _toast(context, _err(context, res));
        return false;
      }

      final reason = TextEditingController();
      DateTime? until;
      int? days = 30;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: Text(l10n.orgsPauseTitle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.orgsPauseBody),
                  const SizedBox(height: 12),
                  RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.orgsPauseOneMonth),
                    value: true,
                    groupValue: days != null,
                    onChanged: (_) => setS(() {
                      days = 30;
                      until = null;
                    }),
                  ),
                  RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(until == null ? l10n.orgsPausePickDate : l10n.orgsPauseUntil(DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(until!))),
                    value: false,
                    groupValue: days != null,
                    onChanged: (_) async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: now.add(const Duration(days: 1)),
                        firstDate: now.add(const Duration(days: 1)),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (d != null) {
                        setS(() {
                          until = d;
                          days = null;
                        });
                      }
                    },
                  ),
                  TextField(controller: reason, decoration: InputDecoration(labelText: l10n.orgsPauseReasonHint)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
              TextButton(
                onPressed: (days == null && until == null) ? null : () => Navigator.pop(ctx, true),
                child: Text(l10n.orgsPauseButton),
              ),
            ],
          ),
        ),
      );
      if (ok != true || !context.mounted) return false;
      final body = <String, dynamic>{};
      if (until != null) {
        body['until'] = DateFormat('yyyy-MM-dd').format(until!);
      } else {
        body['days'] = days;
      }
      if (reason.text.trim().isNotEmpty) body['reason'] = reason.text.trim();
      final res = await api.post('/superadmin/organizations/$id/pause', body);
      if (!context.mounted) return false;
      if (res.statusCode == 200) {
        _toast(context, l10n.orgsPausedToast);
        return true;
      }
      _toast(context, _err(context, res));
    } catch (e) {
      if (context.mounted) _toast(context, AppLocalizations.of(context).commonNetworkError);
    }
    return false;
  }

  static Future<bool> edit(
    BuildContext context,
    Map org, {
    List<Map<String, dynamic>> admins = const [],
  }) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditOrganizationScreen(
          org: Map<String, dynamic>.from(org),
          admins: admins,
        ),
      ),
    );
    return changed == true;
  }

  static Future<bool> delete(BuildContext context, Map org) async {
    final l10n = AppLocalizations.of(context);
    final api = Provider.of<ApiService>(context, listen: false);
    final name = org['name']?.toString() ?? '';
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.orgsDeleteTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.orgsDeleteBody),
              const SizedBox(height: 12),
              Text(l10n.orgsDeleteConfirmPrompt(name)),
              TextField(controller: ctrl, onChanged: (_) => setS(() {})),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
            TextButton(
              onPressed: ctrl.text == name ? () => Navigator.pop(ctx, true) : null,
              child: Text(l10n.commonDelete, style: const TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return false;
    try {
      final res = await api.deleteWithBody('/superadmin/organizations/${org['id']}', {'confirm_name': ctrl.text});
      if (!context.mounted) return false;
      if (res.statusCode == 200) {
        _toast(context, l10n.orgsDeletedToast);
        return true;
      }
      _toast(context, _err(context, res));
    } catch (e) {
      if (context.mounted) _toast(context, AppLocalizations.of(context).commonNetworkError);
    }
    return false;
  }
}
