import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final Set<String> _targetRoles = {};
  final Set<String> _targetGrades = {};
  bool _sending = false;

  List<dynamic> _history = [];
  bool _loadingHistory = false;

  // Real grades that actually exist as classes in this tenant, instead of a
  // guessed 9-12 range that may not match this school's actual grade levels.
  List<dynamic> _tenantClasses = [];
  List<String> get _gradeOptions {
    final set = <String>{};
    for (final c in _tenantClasses) {
      final grade = c['grade']?.toString();
      if (grade != null && grade.isNotEmpty) set.add(grade);
    }
    final list = set.toList()..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    return list;
  }

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/classes');
      if (res.statusCode == 200 && mounted) {
        setState(() => _tenantClasses = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load classes for grade filter: $e');
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/announcements');
      if (res.statusCode == 200 && mounted) {
        setState(() => _history = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load announcements: $e');
    }
    if (mounted) setState(() => _loadingHistory = false);
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty || _content.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminAnnouncementsTitleRequired)));
      return;
    }
    setState(() => _sending = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/announcements', {
        'title': _title.text.trim(),
        'content': _content.text.trim(),
        'target_roles': _targetRoles.toList(),
        'target_grades': _targetGrades.toList(),
      });
      if (res.statusCode == 200 || res.statusCode == 201) {
        _title.clear();
        _content.clear();
        setState(() {
          _targetRoles.clear();
          _targetGrades.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminAnnouncementsSent)));
        _loadHistory();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminAnnouncementsSendFailed), backgroundColor: AppConstants.error));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).adminAnnouncementsSendFailed), backgroundColor: AppConstants.error));
    }
    if (mounted) setState(() => _sending = false);
  }

  String _formatTime(String? raw) {
    if (raw == null) return '';
    try {
      final date = DateTime.parse(raw);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.announcements),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.adminAnnouncementsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppConstants.primary), onPressed: _loadHistory),
          const LanguageToggle(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        color: AppConstants.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.adminAnnouncementsNewHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  const SizedBox(height: AppConstants.spaceMd),
                  TextField(
                    controller: _title,
                    decoration: InputDecoration(
                      label: Text.rich(TextSpan(text: l10n.adminAnnouncementsTitleLabel, children: const [
                        TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                      ])),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _content,
                    maxLines: 4,
                    decoration: InputDecoration(
                      label: Text.rich(TextSpan(text: l10n.adminAnnouncementsMessageLabel, children: const [
                        TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                      ])),
                      alignLabelWithHint: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  Text(l10n.adminAnnouncementsSendToHint, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(l10n.adminAnnouncementsTeachers, _targetRoles.contains('teacher'), () => setState(() => _targetRoles.contains('teacher') ? _targetRoles.remove('teacher') : _targetRoles.add('teacher'))),
                      _chip(l10n.adminAnnouncementsStudents, _targetRoles.contains('student'), () => setState(() => _targetRoles.contains('student') ? _targetRoles.remove('student') : _targetRoles.add('student'))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(l10n.adminAnnouncementsLimitGradesHint, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                  const SizedBox(height: 6),
                  _gradeOptions.isEmpty
                      ? Text(l10n.adminAnnouncementsNoClassesYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: AppConstants.onSurfaceVariant)))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _gradeOptions
                              .map((g) => _chip(l10n.adminAnnouncementsGradeChip(g), _targetGrades.contains(g), () => setState(() => _targetGrades.contains(g) ? _targetGrades.remove(g) : _targetGrades.add(g))))
                              .toList(),
                        ),
                  const SizedBox(height: AppConstants.spaceMd),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.campaign, size: 18, color: Colors.white),
                      label: Text(_sending ? l10n.adminAnnouncementsSending : l10n.adminAnnouncementsSendButton, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                      style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, padding: const EdgeInsets.symmetric(vertical: 13)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.adminAnnouncementsSentHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceSm),
            if (_loadingHistory)
              const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
            else if (_history.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
                child: Text(l10n.adminAnnouncementsNoneSentYet, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              )
            else
              ..._history.map((a) {
                final roles = (a['target_roles'] as List?) ?? [];
                final grades = (a['target_grades'] as List?) ?? [];
                final scope = roles.isEmpty && grades.isEmpty
                    ? l10n.adminAnnouncementsEveryone
                    : [
                        if (roles.isNotEmpty) roles.join(', '),
                        if (grades.isNotEmpty) l10n.adminAnnouncementsGradesScope(grades.join(', ')),
                      ].join(' • ');
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(a['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface)))),
                          Text(_formatTime(a['created_at']?.toString()), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(a['content']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant))),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(8)),
                        child: Text(scope.toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onPrimaryContainer))),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppConstants.primary : AppConstants.background,
          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
          border: Border.all(color: selected ? AppConstants.primary : AppConstants.outlineVariant),
        ),
        child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: selected ? Colors.white : AppConstants.onSurfaceVariant))),
      ),
    );
  }
}
