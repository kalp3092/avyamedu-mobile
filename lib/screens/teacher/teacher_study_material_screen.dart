import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/link_preview_card.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class TeacherStudyMaterialScreen extends StatefulWidget {
  const TeacherStudyMaterialScreen({Key? key}) : super(key: key);

  @override
  State<TeacherStudyMaterialScreen> createState() => _TeacherStudyMaterialScreenState();
}

class _TeacherStudyMaterialScreenState extends State<TeacherStudyMaterialScreen> {
  bool _isLoading = true;
  bool _isUploading = false;
  List<dynamic> _materials = [];

  final _titleController = TextEditingController();
  final _linkController = TextEditingController();
  final _linkFocusNode = FocusNode();
  String _selectedClass = '';
  String _selectedSubject = '';
  PlatformFile? _pickedFile;
  Map<String, dynamic>? _linkPreview;
  bool _fetchingPreview = false;

  // Admin sees every class/subject taught in the tenant; teachers only see their own.
  List<dynamic> _tenantClasses = [];
  List<dynamic> _tenantTeachers = [];

  List<String> get _classes {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.role == 'admin' || (user?.assignedClasses ?? []).isEmpty) {
      if (_tenantClasses.isNotEmpty) {
        return _tenantClasses.map((c) => '${c['grade']}-${c['section']}'.toString()).toSet().toList();
      }
    }
    return user?.assignedClasses ?? [];
  }

  List<String> get _subjects {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.role == 'admin' || (user?.subjects ?? []).isEmpty) {
      if (_tenantTeachers.isNotEmpty) {
        final set = <String>{};
        for (final t in _tenantTeachers) {
          for (final s in (t['subjects'] as List? ?? [])) {
            set.add(s.toString());
          }
        }
        if (set.isNotEmpty) return set.toList()..sort();
      }
    }
    return user?.subjects ?? [];
  }

  @override
  void initState() {
    super.initState();
    _load();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.role == 'admin' || (user?.assignedClasses ?? []).isEmpty || (user?.subjects ?? []).isEmpty) {
      _loadTenantOptions();
    } else {
      if ((user?.assignedClasses ?? []).isNotEmpty) _selectedClass = user!.assignedClasses!.first;
      if ((user?.subjects ?? []).isNotEmpty) _selectedSubject = user!.subjects!.first;
    }
    // Mirrors the web form's onBlur behaviour: fetch the OG preview once the
    // teacher moves away from the link field, not on every keystroke.
    _linkFocusNode.addListener(() {
      if (!_linkFocusNode.hasFocus) _fetchLinkPreview();
    });
  }

  Future<void> _loadTenantOptions() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final classesRes = await apiService.get('/classes');
      final teachersRes = await apiService.get('/teachers');
      if (classesRes.statusCode == 200) _tenantClasses = jsonDecode(classesRes.body);
      if (teachersRes.statusCode == 200) _tenantTeachers = jsonDecode(teachersRes.body);
      if (mounted) {
        setState(() {
          if (_selectedClass.isEmpty && _classes.isNotEmpty) _selectedClass = _classes.first;
          if (_selectedSubject.isEmpty && _subjects.isNotEmpty) _selectedSubject = _subjects.first;
        });
      }
    } catch (e) {
      print('Failed to load tenant classes/subjects: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _linkController.dispose();
    _linkFocusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchLinkPreview() async {
    final url = _linkController.text.trim();
    if (url.isEmpty) {
      setState(() => _linkPreview = null);
      return;
    }
    setState(() => _fetchingPreview = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/academics/link-preview', params: {'url': url});
      if (res.statusCode == 200) {
        setState(() => _linkPreview = Map<String, dynamic>.from(jsonDecode(res.body)));
      } else {
        setState(() => _linkPreview = null);
      }
    } catch (e) {
      setState(() => _linkPreview = null);
    }
    if (mounted) setState(() => _fetchingPreview = false);
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/academics/study-materials');
      if (res.statusCode == 200) {
        setState(() => _materials = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load study materials: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result != null && result.files.isNotEmpty) {
      final picked = result.files.first;
      if (picked.size > AppConstants.maxUploadBytes || (picked.bytes != null && picked.bytes!.length > AppConstants.maxUploadBytes)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File exceeds 2 MB limit. Please select a smaller or compressed document.'),
              backgroundColor: AppConstants.error,
            ),
          );
        }
        return;
      }
      setState(() => _pickedFile = picked);
    }
  }

  Future<void> _upload() async {
    final linkUrl = _linkController.text.trim();
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty || (_pickedFile?.bytes == null && linkUrl.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherStudyMaterialTitleLinkRequired)));
      return;
    }
    if (_selectedClass.isEmpty || _selectedSubject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherStudyMaterialClassSubjectRequired)));
      return;
    }

    setState(() => _isUploading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      String? fileUrl;
      String? fileName;
      if (_pickedFile?.bytes != null) {
        final uploadResult = await apiService.uploadFile(_pickedFile!.bytes!, _pickedFile!.name);
        fileUrl = uploadResult['url'];
        fileName = uploadResult['filename'] ?? _pickedFile!.name;
      }

      await apiService.post('/academics/study-materials', {
        'title': _titleController.text.trim(),
        'grade': _selectedClass,
        'subject': _selectedSubject,
        'file_url': fileUrl ?? '',
        'filename': fileName ?? '',
        'link_url': linkUrl,
        'link_title': _linkPreview?['title']?.toString() ?? '',
        'link_description': _linkPreview?['description']?.toString() ?? '',
        'link_image': _linkPreview?['image']?.toString() ?? '',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherStudyMaterialUploadSuccess)));
        _titleController.clear();
        _linkController.clear();
        setState(() {
          _pickedFile = null;
          _linkPreview = null;
        });
      }
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherStudyMaterialUploadFailed)));
    }
    if (mounted) setState(() => _isUploading = false);
  }

  Future<void> _delete(String id) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.delete('/academics/study-materials/$id');
      _load();
    } catch (e) {
      print('Failed to delete material: $e');
    }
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open document')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open document: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = Provider.of<AuthProvider>(context).user;
    final canManage = user?.role == 'teacher' || user?.role == 'admin';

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
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (canManage) ...[
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.teacherStudyMaterialUploadHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                    const SizedBox(height: AppConstants.spaceMd),
                    TextField(controller: _titleController, decoration: InputDecoration(labelText: l10n.teacherStudyMaterialResourceTitle, hintText: l10n.teacherStudyMaterialResourceTitleHint)),
                    const SizedBox(height: AppConstants.spaceMd),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _classes.contains(_selectedClass) ? _selectedClass : null,
                            isExpanded: true,
                            hint: Text(_classes.isEmpty ? l10n.teacherStudyMaterialNoClassesYet : l10n.teacherStudyMaterialChooseClass, style: const TextStyle(fontSize: 12)),
                            decoration: InputDecoration(labelText: l10n.teacherStudyMaterialTargetClass),
                            items: _classes.map((c) => DropdownMenuItem(value: c, child: Text(l10n.studyMaterialClassLabel(c), overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
                            onChanged: (v) => setState(() => _selectedClass = v ?? _selectedClass),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceSm),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _subjects.contains(_selectedSubject) ? _selectedSubject : null,
                            isExpanded: true,
                            hint: Text(_subjects.isEmpty ? l10n.teacherStudyMaterialNoSubjectsYet : l10n.teacherStudyMaterialChooseSubject, style: const TextStyle(fontSize: 12)),
                            decoration: InputDecoration(labelText: l10n.teacherStudyMaterialSubjectLabel),
                            items: _subjects.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
                            onChanged: (v) => setState(() => _selectedSubject = v ?? _selectedSubject),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    OutlinedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.attach_file_rounded, size: 16),
                      label: Text(_pickedFile?.name ?? l10n.teacherStudyMaterialChooseFile, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    TextField(
                      controller: _linkController,
                      focusNode: _linkFocusNode,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(labelText: l10n.teacherStudyMaterialPasteLink, hintText: l10n.teacherStudyMaterialLinkHint),
                      onSubmitted: (_) => _fetchLinkPreview(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.teacherStudyMaterialFileOrLinkHint,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                    ),
                    if (_fetchingPreview) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.primary)),
                          const SizedBox(width: 8),
                          Text(l10n.teacherStudyMaterialFetchingPreview, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                    ],
                    if (!_fetchingPreview && _linkPreview != null && _linkController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      LinkPreviewCard(
                        url: _linkController.text.trim(),
                        title: _linkPreview?['title']?.toString(),
                        description: _linkPreview?['description']?.toString(),
                        image: _linkPreview?['image']?.toString(),
                      ),
                    ],
                    const SizedBox(height: AppConstants.spaceMd),
                    ElevatedButton(
                      onPressed: _isUploading ? null : _upload,
                      child: _isUploading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(l10n.teacherStudyMaterialPublish, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),
            ],
            Text(l10n.teacherStudyMaterialAvailableResources, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceSm),
            if (_isLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()))
            else if (_materials.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLow, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
                child: Text(l10n.teacherStudyMaterialNoneFound, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              )
            else
              ..._materials.map((mat) {
                final linkUrl = mat['link_url']?.toString() ?? '';
                final hasLink = linkUrl.isNotEmpty;
                return Container(
                  margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(20)),
                            child: Text(
                              (mat['subject']?.toString() ?? l10n.attendanceGeneralSubject).toUpperCase(),
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onPrimaryContainer)),
                            ),
                          ),
                          Text(l10n.studyMaterialClassLabel(mat['grade']?.toString() ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Text(mat['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                      const SizedBox(height: AppConstants.spaceSm),
                      if (hasLink)
                        LinkPreviewCard(
                          url: linkUrl,
                          title: mat['link_title']?.toString(),
                          description: mat['link_description']?.toString(),
                          image: mat['link_image']?.toString(),
                        ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!hasLink)
                            TextButton.icon(
                              onPressed: () => _open(mat['file_url']?.toString()),
                              icon: const Icon(Icons.download_outlined, size: 15),
                              label: Text(l10n.teacherStudyMaterialDownload, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                            ),
                          if (canManage)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error),
                              onPressed: () => _delete(mat['id'].toString()),
                            ),
                        ],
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
}
