import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/link_preview_card.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

class StudentStudyMaterialScreen extends StatefulWidget {
  const StudentStudyMaterialScreen({Key? key}) : super(key: key);

  @override
  State<StudentStudyMaterialScreen> createState() => _StudentStudyMaterialScreenState();
}

class _StudentStudyMaterialScreenState extends State<StudentStudyMaterialScreen> {
  bool _isLoading = true;
  List<dynamic> _materials = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    if (forceRefresh || _materials.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final res = await apiService.getCached(
        '/academics/study-materials',
        params: {'grade': user?.grade ?? ''},
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _materials = cached;
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _materials = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load study materials: $e');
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

  Future<void> _openResource(String? url) async {
    final full = _attachmentUrl(url);
    if (full.isEmpty) return;
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final launched = await apiService.launchAttachmentUrl(full);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).studyMaterialResourceOpenFailed)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).studyMaterialResourceOpenFailed)));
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
        title: Text(l10n.studyMaterialTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _load(forceRefresh: true),
              child: _materials.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        Center(
                          child: Text(
                            l10n.studyMaterialNoneFound,
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _materials.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppConstants.spaceSm),
                      itemBuilder: (context, index) {
                        final mat = _materials[index];
                        final linkUrl = mat['link_url']?.toString() ?? '';
                        final hasLink = linkUrl.isNotEmpty;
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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _subjectBadge(mat['subject']?.toString() ?? l10n.attendanceGeneralSubject),
                                  Text(
                                    l10n.studyMaterialClassLabel(mat['grade']?.toString() ?? ''),
                                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8.0),
                              Text(
                                mat['title']?.toString() ?? '',
                                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                              ),
                              if (!hasLink) ...[
                                const SizedBox(height: 2.0),
                                Text(
                                  l10n.studyMaterialFileLabel(mat['filename']?.toString() ?? ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                                ),
                              ],
                              if (hasLink) ...[
                                const SizedBox(height: AppConstants.spaceSm),
                                LinkPreviewCard(
                                  url: linkUrl,
                                  title: mat['link_title']?.toString(),
                                  description: mat['link_description']?.toString(),
                                  image: mat['link_image']?.toString(),
                                ),
                              ],
                              const SizedBox(height: AppConstants.spaceSm),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    l10n.studyMaterialUploadedLabel(_fmtDate(mat['created_at']?.toString(), locale)),
                                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                                  ),
                                  if (!hasLink)
                                    TextButton.icon(
                                      onPressed: () => _openResource(mat['file_url']?.toString()),
                                      icon: const Icon(Icons.visibility_outlined, size: 15),
                                      label: Text(l10n.studyMaterialViewResource, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                                    ),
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
}
