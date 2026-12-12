import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class ChatLogsScreen extends StatefulWidget {
  const ChatLogsScreen({super.key});

  @override
  State<ChatLogsScreen> createState() => _ChatLogsScreenState();
}

class _ChatLogsScreenState extends State<ChatLogsScreen> {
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
      final res = await api.get('/admin/chat-logs');
      if (res.statusCode == 200 && mounted) {
        setState(() => _logs = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load chat logs: $e');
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filtered = _logs.where((l) {
      final q = _search.toLowerCase();
      return q.isEmpty ||
          (l['sender_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (l['receiver_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (l['content']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.adminChatLogsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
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
                hintText: l10n.adminChatLogsSearchHint,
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
                              child: Text(l10n.adminChatLogsNoMessagesFound, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceMd),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final m = filtered[index];
                            final isDeleted = m['is_deleted'] == true;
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
                                        child: Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(text: m['sender_name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                                              const TextSpan(text: '  →  ', style: TextStyle(color: AppConstants.outline)),
                                              TextSpan(text: m['receiver_name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                                            ],
                                          ),
                                          style: GoogleFonts.inter(fontSize: 12),
                                        ),
                                      ),
                                      Text(_formatTime(m['created_at']?.toString()), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isDeleted ? l10n.adminChatLogsDeletedBySender : (m['content']?.toString() ?? ''),
                                    style: GoogleFonts.inter(
                                      textStyle: TextStyle(
                                        fontSize: 11.5,
                                        fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
                                        color: isDeleted ? AppConstants.outline : AppConstants.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(6)),
                                    child: Text('${_roleLabel(l10n, m['sender_role']?.toString() ?? '')} → ${_roleLabel(l10n, m['receiver_role']?.toString() ?? '')}'.toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant))),
                                  ),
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
