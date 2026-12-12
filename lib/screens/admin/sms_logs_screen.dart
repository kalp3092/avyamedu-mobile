import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class SmsLogsScreen extends StatefulWidget {
  const SmsLogsScreen({super.key});

  @override
  State<SmsLogsScreen> createState() => _SmsLogsScreenState();
}

class _SmsLogsScreenState extends State<SmsLogsScreen> {
  List<dynamic> _logs = [];
  bool _loading = false;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/admin/sms-logs');
      if (res.statusCode == 200 && mounted) {
        setState(() => _logs = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load SMS logs: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  String _formatTime(String? raw) {
    if (raw == null) return '';
    try {
      final date = DateTime.parse(raw);
      return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'sent':
      case 'delivered':
        return AppConstants.emerald;
      case 'failed':
        return AppConstants.error;
      default:
        return AppConstants.amber;
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'sent':
        return l10n.adminSmsLogsStatusSent;
      case 'delivered':
        return l10n.adminSmsLogsStatusDelivered;
      case 'failed':
        return l10n.adminSmsLogsStatusFailed;
      default:
        return l10n.adminSmsLogsStatusPending;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filtered = _logs.where((l) {
      final q = _search.toLowerCase();
      return q.isEmpty ||
          (l['recipient_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (l['recipient_phone']?.toString().toLowerCase().contains(q) ?? false) ||
          (l['content']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.adminSmsLogsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppConstants.primary), onPressed: _load),
          const LanguageToggle(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: l10n.adminSmsLogsSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20, color: AppConstants.outline),
                filled: true,
                fillColor: AppConstants.surfaceContainerLowest,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusFull), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: AppConstants.primary,
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                  : filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppConstants.spaceLg),
                              child: Text(l10n.adminSmsLogsNoRecordsFound, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceMd),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final s = filtered[index];
                            final status = s['status']?.toString() ?? 'pending';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(s['recipient_name']?.toString().isNotEmpty == true ? s['recipient_name'].toString() : l10n.adminSmsLogsUnknownRecipient, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                            Text(s['recipient_phone']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: _statusColor(status).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                        child: Text(_statusLabel(l10n, status), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: _statusColor(status)))),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(s['content']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant))),
                                  const SizedBox(height: 6),
                                  Text(l10n.adminSmsLogsSentBy(s['sender_name']?.toString() ?? l10n.adminSmsLogsSystemFallback, _formatTime(s['created_at']?.toString())), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                                ],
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
