import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class StudentHomeworkScreen extends StatefulWidget {
  const StudentHomeworkScreen({Key? key}) : super(key: key);

  @override
  State<StudentHomeworkScreen> createState() => _StudentHomeworkScreenState();
}

class _StudentHomeworkScreenState extends State<StudentHomeworkScreen> {
  bool _isLoading = true;
  String? _error;
  List<dynamic> _homework = [];
  String _activeTab = 'active'; // active | past

  @override
  void initState() {
    super.initState();
    _fetchHomework();
  }

  Future<void> _fetchHomework({bool forceRefresh = false}) async {
    setState(() {
      if (forceRefresh || _homework.isEmpty) _isLoading = true;
      _error = null;
    });
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;

    if (user?.grade == null || user?.section == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final res = await apiService.getCached(
        '/homework',
        params: {'grade': user!.grade!, 'section': user.section!},
        freshFor: const Duration(seconds: 90),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _homework = cached;
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _homework = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load homework: $e');
      if (mounted) setState(() => _error = AppLocalizations.of(context).homeworkLoadFailed);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _openUrl(String url) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final launched = await apiService.launchAttachmentUrl(url);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).homeworkLinkOpenFailed)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).homeworkLinkOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final active = _homework.where((hw) => (hw['due_date']?.toString() ?? '') .compareTo(todayStr) >= 0).toList();
    final past = _homework.where((hw) => (hw['due_date']?.toString() ?? '').compareTo(todayStr) < 0).toList();
    final visible = _activeTab == 'active' ? active : past;

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.homeworkHubTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          if (_error != null)
            Container(
              margin: const EdgeInsets.all(AppConstants.spaceMd),
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(color: AppConstants.errorContainer, borderRadius: BorderRadius.circular(12)),
              child: Text(_error!, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.onErrorContainer, fontWeight: FontWeight.w600, fontSize: 12))),
            ),
          Row(
            children: [
              Expanded(child: _tabButton(l10n.homeworkAssignedTasksTab(active.length), 'active')),
              Expanded(child: _tabButton(l10n.homeworkPastDeadlinesTab(past.length), 'past')),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                : visible.isEmpty
                    ? Center(
                        child: Text(
                          _activeTab == 'active' ? l10n.homeworkNoActive : l10n.homeworkNoExpired,
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _fetchHomework(forceRefresh: true),
                        color: AppConstants.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          itemCount: visible.length,
                          itemBuilder: (context, index) => _homeworkCard(visible[index], isPast: _activeTab == 'past', l10n: l10n),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, String tab) {
    final isActive = _activeTab == tab;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = tab),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isActive ? AppConstants.primary : Colors.transparent, width: 2))),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? AppConstants.primary : AppConstants.onSurfaceVariant)),
        ),
      ),
    );
  }

  Widget _homeworkCard(dynamic hw, {required bool isPast, required AppLocalizations l10n}) {
    final attachments = (hw['attachments'] as List?) ?? [];
    final link = hw['homework_link']?.toString();

    return Opacity(
      opacity: isPast ? 0.8 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: isPast ? AppConstants.outlineVariant.withOpacity(0.3) : AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text(hw['subject']?.toString() ?? '', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isPast ? AppConstants.onSurfaceVariant : AppConstants.primary))),
                ),
                Text(
                  '${isPast ? l10n.homeworkExpiredLabel : l10n.homeworkDueLabel}: ${hw['due_date'] ?? ''}',
                  style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isPast ? AppConstants.outline : AppConstants.error)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(hw['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            if ((hw['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(hw['description'].toString(), maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppConstants.onSurfaceVariant))),
            ],
            if (link != null && link.isNotEmpty) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _openUrl(link),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.link, size: 15, color: AppConstants.primary),
                      const SizedBox(width: 6),
                      Text(l10n.homeworkOpenReferenceLink, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                    ],
                  ),
                ),
              ),
            ],
            if (attachments.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(l10n.homeworkAttachedFiles, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant, letterSpacing: 0.4))),
              const SizedBox(height: 6),
              ...attachments.map((attStr) {
                final parts = attStr.toString().split('|');
                final name = parts.length > 1 ? parts[0] : l10n.homeworkAttachmentFallback;
                final url = parts.length > 1 ? parts[1] : parts[0];
                return GestureDetector(
                  onTap: () => _openUrl(url),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                    child: Row(
                      children: [
                        const Icon(Icons.description, size: 16, color: AppConstants.primary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)))),
                        const Icon(Icons.download, size: 16, color: AppConstants.outline),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
