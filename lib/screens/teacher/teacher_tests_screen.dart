import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class TeacherTestsScreen extends StatefulWidget {
  const TeacherTestsScreen({Key? key}) : super(key: key);

  @override
  State<TeacherTestsScreen> createState() => _TeacherTestsScreenState();
}

class _TeacherTestsScreenState extends State<TeacherTestsScreen> {
  bool _isLoading = true;
  bool _isUploading = false;
  List<dynamic> _tests = [];

  final _titleController = TextEditingController();
  String _selectedClass = '';
  String _selectedSubject = '';
  PlatformFile? _qPaperFile;
  PlatformFile? _ansKeyFile;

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
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/academics/tests');
      if (res.statusCode == 200) {
        setState(() => _tests = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load tests: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _showUploadSourceSheet(bool isQuestionPaper) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppConstants.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppConstants.outlineVariant.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  isQuestionPaper ? 'Upload Question Paper' : 'Upload Answer Key',
                  style: GoogleFonts.inter(
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppConstants.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.folder_open_rounded, color: AppConstants.primary),
                  ),
                  title: Text(
                    'Internal Storage',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Choose PDF, Word doc, or image file from storage',
                    style: GoogleFonts.inter(fontSize: 12, color: AppConstants.onSurfaceVariant),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickFile(isQuestionPaper);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppConstants.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: AppConstants.primary),
                  ),
                  title: Text(
                    'Take from Camera Directly',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Capture document or page photo using camera',
                    style: GoogleFonts.inter(fontSize: 12, color: AppConstants.onSurfaceVariant),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _captureFromCamera(isQuestionPaper);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _captureFromCamera(bool isQuestionPaper) async {
    try {
      final picker = ImagePicker();
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        final fileName = photo.name.isNotEmpty ? photo.name : 'camera_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final file = PlatformFile(
          name: fileName,
          size: bytes.length,
          bytes: bytes,
        );
        setState(() {
          if (isQuestionPaper) {
            _qPaperFile = file;
          } else {
            _ansKeyFile = file;
          }
        });
      }
    } catch (e) {
      print('Camera pick error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open camera. Please check permissions.')),
        );
      }
    }
  }

  Future<void> _pickFile(bool isQuestionPaper) async {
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
      setState(() {
        if (isQuestionPaper) {
          _qPaperFile = picked;
        } else {
          _ansKeyFile = picked;
        }
      });
    }
  }

  Future<void> _upload() async {
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty || (_qPaperFile == null && _ansKeyFile == null)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherTestsTitleFileRequired)));
      return;
    }
    if (_selectedClass.isEmpty || _selectedSubject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherStudyMaterialClassSubjectRequired)));
      return;
    }

    setState(() => _isUploading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      String? qPaperUrl;
      String? ansKeyUrl;

      if (_qPaperFile?.bytes != null) {
        final res = await apiService.uploadFile(_qPaperFile!.bytes!, _qPaperFile!.name);
        qPaperUrl = res['url']?.toString();
      }
      if (_ansKeyFile?.bytes != null) {
        final res = await apiService.uploadFile(_ansKeyFile!.bytes!, _ansKeyFile!.name);
        ansKeyUrl = res['url']?.toString();
      }

      await apiService.post('/academics/tests', {
        'title': _titleController.text.trim(),
        'grade': _selectedClass,
        'subject': _selectedSubject,
        if (qPaperUrl != null) 'question_paper_url': qPaperUrl,
        if (ansKeyUrl != null) 'answer_key_url': ansKeyUrl,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherTestsPublishSuccess)));
        _titleController.clear();
        setState(() {
          _qPaperFile = null;
          _ansKeyFile = null;
        });
      }
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherTestsPublishFailed)));
    }
    if (mounted) setState(() => _isUploading = false);
  }

  Future<void> _delete(String id) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.delete('/academics/tests/$id');
      _load();
    } catch (e) {
      print('Failed to delete test: $e');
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
        title: Text(l10n.testsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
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
                    Text(l10n.teacherTestsPublishHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                    const SizedBox(height: AppConstants.spaceMd),
                    TextField(controller: _titleController, decoration: InputDecoration(labelText: l10n.teacherTestsTestTitle, hintText: l10n.teacherTestsTestTitleHint)),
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
                      onPressed: () => _showUploadSourceSheet(true),
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: Text(_qPaperFile?.name ?? l10n.teacherTestsQuestionPaperOptional, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    OutlinedButton.icon(
                      onPressed: () => _showUploadSourceSheet(false),
                      icon: const Icon(Icons.vpn_key_outlined, size: 16),
                      label: Text(_ansKeyFile?.name ?? l10n.teacherTestsAnswerKeyOptional, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    ElevatedButton(
                      onPressed: _isUploading ? null : _upload,
                      child: _isUploading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(l10n.teacherTestsUploadButton, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),
            ],
            Text(l10n.teacherTestsPapersKeysHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceSm),
            if (_isLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()))
            else if (_tests.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLow, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
                child: Text(l10n.teacherTestsNoneFound, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              )
            else
              ..._tests.map((test) {
                final qPaper = test['question_paper_url']?.toString();
                final ansKey = test['answer_key_url']?.toString();
                return Container(
                  margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(20)),
                            child: Text(
                              (test['subject']?.toString() ?? l10n.attendanceGeneralSubject).toUpperCase(),
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onPrimaryContainer)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(l10n.studyMaterialClassLabel(test['grade']?.toString() ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Text(test['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          if (qPaper != null && qPaper.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => _open(qPaper),
                              icon: const Icon(Icons.description_outlined, size: 15),
                              label: Text(l10n.testsQuestionPaper, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            ),
                          if (ansKey != null && ansKey.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => _open(ansKey),
                              icon: const Icon(Icons.vpn_key_outlined, size: 15),
                              label: Text(l10n.testsAnswerKey, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            ),
                          const Spacer(),
                          if (canManage)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error),
                              onPressed: () => _delete(test['id'].toString()),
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
