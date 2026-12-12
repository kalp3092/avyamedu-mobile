import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

// A file picked from the device but not yet uploaded to the backend.
class _PendingAttachment {
  final String name;
  final String mimeType;
  final Uint8List bytes;
  _PendingAttachment({required this.name, required this.mimeType, required this.bytes});
}

class TeacherHomeworkScreen extends StatefulWidget {
  const TeacherHomeworkScreen({Key? key}) : super(key: key);

  @override
  State<TeacherHomeworkScreen> createState() => _TeacherHomeworkScreenState();
}

class _TeacherHomeworkScreenState extends State<TeacherHomeworkScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _linkController = TextEditingController();

  List<String> _subjects = [];
  List<String> _assignedClasses = [];
  late String _subject;
  late String _selectedClass;
  DateTime? _dueDate;
  String? _editingId;

  List<dynamic> _homeworkList = [];
  String _activeTab = 'active'; // active | past
  bool _isLoading = false;
  String? _message;
  bool _messageIsSuccess = false;
  bool _formOpen = false;

  // Attachment states — mirrors the picker/upload pattern used in
  // ChatConversationScreen (Document + Gallery pickers via file_picker).
  List<String> _existingAttachments = []; // already-uploaded "name|url" strings
  List<_PendingAttachment> _pendingAttachments = []; // picked but not yet uploaded
  bool _isUploadingAttachments = false;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.subjects != null && user!.subjects!.isNotEmpty) _subjects = user.subjects!;
    if (user?.assignedClasses != null && user!.assignedClasses!.isNotEmpty) _assignedClasses = user.assignedClasses!;
    _subject = _subjects.isNotEmpty ? _subjects.first : '';
    _selectedClass = _assignedClasses.isNotEmpty ? _assignedClasses.first : '';
    _loadHomework();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _loadHomework() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/homework');
      if (res.statusCode == 200) {
        setState(() => _homeworkList = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load homework assignments: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _titleController.clear();
      _descController.clear();
      _linkController.clear();
      _dueDate = null;
      _existingAttachments = [];
      _pendingAttachments = [];
      _formOpen = false;
    });
  }

  void _loadIntoForm(dynamic hw) {
    setState(() {
      _editingId = hw['id'].toString();
      _titleController.text = hw['title']?.toString() ?? '';
      _descController.text = hw['description']?.toString() ?? '';
      _linkController.text = hw['homework_link']?.toString() ?? '';
      _subject = _subjects.contains(hw['subject']) ? hw['subject'] : (_subjects.isNotEmpty ? _subjects.first : (hw['subject']?.toString() ?? ''));
      final cls = '${hw['grade']}-${hw['section']}';
      _selectedClass = _assignedClasses.contains(cls) ? cls : (_assignedClasses.isNotEmpty ? _assignedClasses.first : cls);
      _dueDate = DateTime.tryParse(hw['due_date']?.toString() ?? '');
      _existingAttachments = List<String>.from((hw['attachments'] as List?) ?? []);
      _pendingAttachments = [];
      _formOpen = true;
    });
  }

  // --- Attachment Picking & Upload ---

  Future<void> _pickAttachments({required FileType type, List<String>? allowedExtensions}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      const maxBytes = AppConstants.maxUploadBytes;
      final oversized = result.files.any((f) => f.size > maxBytes || ((f.bytes?.length ?? 0) > maxBytes));
      if (oversized && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('One or more files exceed the 2 MB limit and were skipped.'),
            backgroundColor: AppConstants.error,
          ),
        );
      }

      final newFiles = result.files
          .where((f) => f.bytes != null && f.size <= maxBytes && f.bytes!.length <= maxBytes)
          .map((f) => _PendingAttachment(name: f.name, mimeType: _guessMime(f.name), bytes: f.bytes!))
          .toList();

      setState(() => _pendingAttachments.addAll(newFiles));
    } catch (e) {
      print('Attachment pick failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).teacherHomeworkPickerFailed), backgroundColor: AppConstants.error),
        );
      }
    }
  }

  String _guessMime(String name) {
    final ext = name.split('.').last.toLowerCase();
    const imgExts = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
    if (imgExts.contains(ext)) return 'image/$ext';
    return 'application/octet-stream';
  }

  bool _looksLikeImage(String attachmentStr) {
    final urlPart = attachmentStr.contains('|') ? attachmentStr.split('|').last : attachmentStr;
    final ext = urlPart.split('.').last.split('?').first.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty || _dueDate == null) {
      setState(() { _messageIsSuccess = false; _message = l10n.teacherHomeworkTitleDateRequired; });
      return;
    }
    setState(() => _message = null);
    final apiService = Provider.of<ApiService>(context, listen: false);

    // Upload any newly picked files first, same flow as the chat screen.
    final List<String> uploadedAttachments = [];
    if (_pendingAttachments.isNotEmpty) {
      setState(() => _isUploadingAttachments = true);
      try {
        for (final f in _pendingAttachments) {
          final result = await apiService.uploadFile(f.bytes, f.name);
          final url = result['url']?.toString();
          if (url != null && url.isNotEmpty) {
            uploadedAttachments.add('${f.name}|$url');
          }
        }
      } catch (e) {
        print('Attachment upload failed: $e');
        setState(() {
          _isUploadingAttachments = false;
          _messageIsSuccess = false;
          _message = l10n.teacherHomeworkAttachmentUploadFailed;
        });
        return;
      }
      setState(() => _isUploadingAttachments = false);
    }

    final parts = _selectedClass.split('-');
    final dueStr = '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}';

    final payload = {
      'title': _titleController.text.trim(),
      'description': _descController.text.trim(),
      'subject': _subject,
      'grade': parts[0],
      'section': parts.length > 1 ? parts[1] : '',
      'due_date': dueStr,
      'attachments': [..._existingAttachments, ...uploadedAttachments],
      'homework_link': _linkController.text.trim(),
    };

    try {
      final res = _editingId != null ? await apiService.put('/homework/$_editingId', payload) : await apiService.post('/homework', payload);
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          _messageIsSuccess = true;
          _message = _editingId != null ? l10n.teacherHomeworkUpdateSuccess : l10n.teacherHomeworkAssignSuccess;
        });
        _resetForm();
        _loadHomework();
      } else {
        throw Exception('Status ${res.statusCode}');
      }
    } catch (e) {
      print('Failed to save homework: $e');
      setState(() {
        _messageIsSuccess = false;
        _message = _editingId != null ? l10n.teacherHomeworkUpdateFailed : l10n.teacherHomeworkAssignFailed;
      });
    }
  }

  Future<void> _delete(String id) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.teacherHomeworkDeleteTitle),
        content: Text(l10n.teacherHomeworkDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error))),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.delete('/homework/$id');
      if (res.statusCode == 200 || res.statusCode == 204) {
        setState(() { _messageIsSuccess = true; _message = l10n.teacherHomeworkDeletedMsg; });
        _loadHomework();
      } else {
        throw Exception('Status ${res.statusCode}');
      }
    } catch (e) {
      print('Failed to delete homework: $e');
      setState(() { _messageIsSuccess = false; _message = l10n.teacherHomeworkDeleteFailed; });
    }
  }

  void _duplicate(dynamic hw) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _editingId = null;
      _titleController.text = hw['title']?.toString() ?? '';
      _descController.text = hw['description']?.toString() ?? '';
      _linkController.text = hw['homework_link']?.toString() ?? '';
      _subject = _subjects.contains(hw['subject']) ? hw['subject'] : (_subjects.isNotEmpty ? _subjects.first : (hw['subject']?.toString() ?? ''));
      final cls = '${hw['grade']}-${hw['section']}';
      _selectedClass = _assignedClasses.contains(cls) ? cls : (_assignedClasses.isNotEmpty ? _assignedClasses.first : cls);
      _dueDate = null;
      _existingAttachments = List<String>.from((hw['attachments'] as List?) ?? []);
      _pendingAttachments = [];
      _formOpen = true;
      _messageIsSuccess = true;
      _message = l10n.teacherHomeworkLoadedToForm;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final active = _homeworkList.where((hw) => (hw['due_date']?.toString() ?? '').compareTo(todayStr) >= 0).toList();
    final past = _homeworkList.where((hw) => (hw['due_date']?.toString() ?? '').compareTo(todayStr) < 0).toList();
    final visible = _activeTab == 'active' ? active : past;

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.teacherHomeworkTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppConstants.primary,
        onPressed: (_subjects.isEmpty || _assignedClasses.isEmpty)
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.teacherHomeworkNoAssignmentPrereq)),
                )
            : () => setState(() => _formOpen = true),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadHomework,
        color: AppConstants.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message != null)
                Container(
                  margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: _messageIsSuccess ? AppConstants.emerald.withOpacity(0.1) : AppConstants.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                  child: Text(_message!, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                ),
              if (_formOpen) _buildForm(l10n),
              if (_formOpen) const SizedBox(height: AppConstants.spaceLg),

              Row(
                children: [
                  Expanded(child: _tabButton(l10n.teacherHomeworkActiveTab(active.length), 'active')),
                  Expanded(child: _tabButton(l10n.teacherHomeworkPastTab(past.length), 'past')),
                ],
              ),
              const Divider(height: 1),
              const SizedBox(height: AppConstants.spaceMd),

              if (_isLoading)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
              else if (visible.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                  child: Center(child: Text(_activeTab == 'active' ? l10n.teacherHomeworkNoActiveAssigned : l10n.teacherHomeworkNoExpiredFound, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                )
              else
                ...visible.map((hw) => _homeworkCard(hw, l10n)),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_editingId != null ? l10n.teacherHomeworkEditHeader : l10n.teacherDashAssignHomework, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              IconButton(icon: const Icon(Icons.close, size: 18), onPressed: _resetForm, padding: EdgeInsets.zero, constraints: const BoxConstraints()),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Row(
            children: [
              Expanded(child: _dropdown(l10n, l10n.teacherStudyMaterialSubjectLabel, _subject, _subjects, (v) => setState(() => _subject = v!))),
              const SizedBox(width: 8),
              Expanded(child: _dropdown(l10n, l10n.teacherHomeworkClassLabel, _selectedClass, _assignedClasses, (v) => setState(() => _selectedClass = v!))),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          _textField(l10n.teacherHomeworkTitleLabel, _titleController, hint: l10n.teacherHomeworkTitleHint, required: true),
          const SizedBox(height: AppConstants.spaceSm),
          _textField(l10n.teacherHomeworkDescriptionLabel, _descController, maxLines: 3, hint: l10n.teacherHomeworkDescriptionHint),
          const SizedBox(height: AppConstants.spaceSm),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: _dueDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
              if (picked != null) setState(() => _dueDate = picked);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                label: Text.rich(TextSpan(text: l10n.teacherHomeworkDueDateLabel, style: const TextStyle(fontSize: 11), children: const [
                  TextSpan(text: ' *', style: TextStyle(color: AppConstants.error, fontSize: 11)),
                ])),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              child: Text(_dueDate != null ? '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}' : l10n.teacherHomeworkSelectDate, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          _textField(l10n.teacherHomeworkReferenceLinkLabel, _linkController, hint: l10n.teacherHomeworkReferenceLinkHint),
          const SizedBox(height: AppConstants.spaceSm),
          _buildAttachmentsSection(l10n),
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isUploadingAttachments ? null : _submit,
                  icon: _isUploadingAttachments
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Icon(_editingId != null ? Icons.save : Icons.send, size: 16),
                  label: Text(
                    _isUploadingAttachments ? l10n.teacherHomeworkUploading : (_editingId != null ? l10n.teacherHomeworkUpdateButton : l10n.teacherDashAssignHomework),
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Attachments UI (Document + Gallery pickers, matches chat screen UX) ---

  Widget _buildAttachmentsSection(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.teacherHomeworkAttachmentsOptional,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant, letterSpacing: 0.4)),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickAttachments(
                  type: FileType.custom,
                  allowedExtensions: const ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'],
                ),
                icon: const Icon(Icons.description_outlined, size: 15),
                label: Text(l10n.teacherHomeworkDocument, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppConstants.primary,
                  side: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.6)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickAttachments(type: FileType.image),
                icon: const Icon(Icons.image_outlined, size: 15),
                label: Text(l10n.teacherHomeworkGallery, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppConstants.primary,
                  side: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.6)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        if (_existingAttachments.isNotEmpty || _pendingAttachments.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ..._existingAttachments.asMap().entries.map((e) => _attachmentChip(
                      name: e.value.contains('|') ? e.value.split('|').first : l10n.homeworkAttachmentFallback,
                      isImage: _looksLikeImage(e.value),
                      onRemove: () => setState(() => _existingAttachments.removeAt(e.key)),
                    )),
                ..._pendingAttachments.asMap().entries.map((e) => _attachmentChip(
                      name: e.value.name,
                      isImage: e.value.mimeType.startsWith('image/'),
                      bytes: e.value.bytes,
                      onRemove: () => setState(() => _pendingAttachments.removeAt(e.key)),
                    )),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _attachmentChip({required String name, required bool isImage, Uint8List? bytes, required VoidCallback onRemove}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppConstants.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4), width: 0.8),
            ),
            child: bytes != null && isImage
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(bytes, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 24, color: AppConstants.primary)),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isImage ? Icons.image_outlined : Icons.description_outlined, size: 22, color: AppConstants.primary),
                      const SizedBox(height: 2),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 7, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
          ),
          Positioned(
            top: -5,
            right: -5,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(color: AppConstants.error, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 10, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown(AppLocalizations l10n, String label, String value, List<String> options, ValueChanged<String?> onChanged) {
    // Guard against the current value (e.g. from an existing record) not being
    // in the options list, which would otherwise crash the DropdownButton.
    final choices = options.contains(value) || value.isEmpty ? options : [value, ...options];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.5))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.isEmpty ? null : value,
          isExpanded: true,
          hint: Text(choices.isEmpty ? l10n.teacherHomeworkNoOptionsYet(label) : label),
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
          items: choices.map((o) => DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _textField(String label, TextEditingController controller, {int maxLines = 1, String? hint, bool required = false}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 12),
      decoration: InputDecoration(
        label: required
            ? Text.rich(TextSpan(text: label, style: const TextStyle(fontSize: 11), children: const [
                TextSpan(text: ' *', style: TextStyle(color: AppConstants.error, fontSize: 11)),
              ]))
            : null,
        labelText: required ? null : label,
        labelStyle: const TextStyle(fontSize: 11),
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 11),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _tabButton(String label, String tab) {
    final isActive = _activeTab == tab;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = tab),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isActive ? AppConstants.primary : Colors.transparent, width: 2))),
        child: Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? AppConstants.primary : AppConstants.onSurfaceVariant))),
      ),
    );
  }

  Widget _homeworkCard(dynamic hw, AppLocalizations l10n) {
    final isPast = _activeTab == 'past';
    return Opacity(
      opacity: isPast ? 0.85 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(l10n.teacherHomeworkGradeSectionLabel(hw['grade']?.toString() ?? '', hw['section']?.toString() ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppConstants.primary))),
            ),
            const SizedBox(height: 8),
            Text(hw['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            if ((hw['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(hw['description'].toString(), maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppConstants.onSurfaceVariant))),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(isPast ? Icons.event_busy : Icons.event, size: 13, color: isPast ? AppConstants.error : AppConstants.onSurfaceVariant),
                const SizedBox(width: 4),
                Text('${isPast ? l10n.homeworkExpiredLabel : l10n.homeworkDueLabel}: ${hw['due_date']}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                const SizedBox(width: 12),
                const Icon(Icons.book, size: 13, color: AppConstants.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(hw['subject']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm),
            const Divider(height: 1),
            const SizedBox(height: AppConstants.spaceSm),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _loadIntoForm(hw),
                    icon: const Icon(Icons.edit, size: 14),
                    label: Text(l10n.teacherHomeworkEdit, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    style: TextButton.styleFrom(foregroundColor: AppConstants.primary, backgroundColor: AppConstants.primary.withOpacity(0.08), padding: const EdgeInsets.symmetric(vertical: 8)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _duplicate(hw),
                    icon: const Icon(Icons.content_copy, size: 14),
                    label: Text(l10n.teacherHomeworkReuse, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    style: TextButton.styleFrom(foregroundColor: AppConstants.onSurface, backgroundColor: AppConstants.background, padding: const EdgeInsets.symmetric(vertical: 8)),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => _delete(hw['id'].toString()),
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error),
                  style: IconButton.styleFrom(backgroundColor: AppConstants.error.withOpacity(0.08)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
