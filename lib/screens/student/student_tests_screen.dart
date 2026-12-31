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
import 'package:intl/intl.dart';

class StudentTestsScreen extends StatefulWidget {
  const StudentTestsScreen({Key? key}) : super(key: key);

  @override
  State<StudentTestsScreen> createState() => _StudentTestsScreenState();
}

class _StudentTestsScreenState extends State<StudentTestsScreen> {
  bool _isLoading = true;
  List<dynamic> _tests = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    if (forceRefresh || _tests.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final res = await apiService.getCached(
        '/academics/tests',
        params: {'grade': user?.grade ?? ''},
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _tests = cached;
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _tests = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load tests: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  String _attachmentUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final baseUri = Uri.parse(AppConstants.baseUrl);
    final origin = '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ":${baseUri.port}" : ""}';
    final normalized = url.startsWith('/') ? url : '/$url';
    return '$origin$normalized';
  }

  Future<void> _open(String? url) async {
    final full = _attachmentUrl(url);
    if (full.isEmpty) return;
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final launched = await apiService.launchAttachmentUrl(full);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).testsOpenFileFailed)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).testsOpenFileFailed)));
      }
    }
  }

  String _fmtDate(String? dateStr, String locale) {
    if (dateStr == null) return '';
    try {
      final d = DateTime.parse(dateStr);
      return '${DateFormat.MMM(locale).format(d)} ${d.day}, ${d.year}';
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.testsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _load(forceRefresh: true),
              child: _tests.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        Center(
                          child: Text(
                            l10n.testsNoneFound,
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _tests.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppConstants.spaceSm),
                      itemBuilder: (context, index) {
                        final test = _tests[index];
                        final qPaper = test['question_paper_url']?.toString();
                        final ansKey = test['answer_key_url']?.toString();
                        return Container(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                            border: Border.all(color: AppConstants.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _subjectBadge(test['subject']?.toString() ?? l10n.attendanceGeneralSubject),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.studyMaterialClassLabel(test['grade']?.toString() ?? ''),
                                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8.0),
                              Text(
                                test['title']?.toString() ?? '',
                                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                l10n.testsUploadedOn(_fmtDate(test['created_at']?.toString(), locale)),
                                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                              ),
                              const SizedBox(height: AppConstants.spaceSm),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (qPaper != null && qPaper.isNotEmpty)
                                    _fileChip(icon: Icons.description_outlined, label: l10n.testsQuestionPaper, onTap: () => _open(qPaper)),
                                  if (ansKey != null && ansKey.isNotEmpty)
                                    _fileChip(icon: Icons.vpn_key_outlined, label: l10n.testsAnswerKey, onTap: () => _open(ansKey), filled: true),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _subjectBadge(String subject) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppConstants.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppConstants.primary.withOpacity(0.2)),
      ),
      child: Text(
        subject.toUpperCase(),
        style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onPrimaryContainer, letterSpacing: 0.3)),
      ),
    );
  }

  Widget _fileChip({required IconData icon, required String label, required VoidCallback onTap, bool filled = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: filled ? AppConstants.primaryContainer : AppConstants.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: filled ? AppConstants.onPrimaryContainer : AppConstants.onSurface),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: filled ? AppConstants.onPrimaryContainer : AppConstants.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
