import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../utils/download_helper.dart';

Map<String, String> _emptyFormRow(String grade, String section) => {
      'first_name': '', 'last_name': '', 'phone': '', 'password': '',
      'grade': grade, 'std': grade, 'section': section, 'roll_number': '', 'parent_guardian_name': '', 'father_name': '',
    };

class TeacherManageStudentsScreen extends StatefulWidget {
  const TeacherManageStudentsScreen({super.key});

  @override
  State<TeacherManageStudentsScreen> createState() => _TeacherManageStudentsScreenState();
}

class _TeacherManageStudentsScreenState extends State<TeacherManageStudentsScreen> {
  String _viewMode = 'manage'; // add | manage | import

  // All students in the teacher's assigned classes.
  List<dynamic> _roster = [];
  bool _loadingRoster = false;
  // The subset of _roster not yet fully assigned to this teacher's
  // subject(s) — i.e. candidates for the Import Students tab. A student's id
  // disappears from this list (and appears in "Manage") the moment they're
  // added via the import flow.
  List<dynamic> _importable = [];
  bool _loadingImportable = false;
  Set<String> get _importableIds => _importable.map((s) => s['id'].toString()).toSet();
  List<dynamic> get _myStudents => _roster.where((s) => !_importableIds.contains(s['id'].toString())).toList();

  final Set<String> _selectedIds = {}; // Manage tab bulk-delete selection
  final Set<String> _importSelectedIds = {}; // Import tab bulk-add selection

  Map<String, String> _singleForm = _emptyFormRow('', '');
  bool _singleSubmitting = false;
  int _singleFormGen = 0; // bumped on reset so TextFormFields (uncontrolled) pick up cleared values

  List<Map<String, String>> _csvRows = [];
  final Set<int> _csvSelectedRows = {};
  Map<int, Map<String, dynamic>> _csvResults = {};
  bool _importingCsv = false;
  bool _addingSelected = false;

  String? _message;
  bool _isError = false;

  List<String> get _assignedClasses => Provider.of<AuthProvider>(context, listen: false).user?.assignedClasses ?? [];

  @override
  void initState() {
    super.initState();
    _loadRoster();
    _loadImportable();
    final classes = _assignedClasses;
    final defaultClass = classes.isNotEmpty ? classes.first.split('-') : ['', ''];
    _singleForm = _emptyFormRow(defaultClass[0], defaultClass.length > 1 ? defaultClass[1] : '');
  }

  Future<void> _loadRoster() async {
    setState(() => _loadingRoster = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/students/roster');
      if (res.statusCode == 200 && mounted) {
        setState(() => _roster = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load roster: $e');
    }
    if (mounted) setState(() => _loadingRoster = false);
  }

  Future<void> _loadImportable() async {
    setState(() => _loadingImportable = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/students/importable');
      if (res.statusCode == 200 && mounted) {
        setState(() => _importable = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load importable students: $e');
    }
    if (mounted) setState(() => _loadingImportable = false);
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadRoster(), _loadImportable()]);
  }

  void _showMessage(String msg, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = msg;
      _isError = error;
    });
  }

  Future<bool> _confirmDialog(String message) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.teacherStudentsConfirmTitle),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error))),
        ],
      ),
    );
    return result ?? false;
  }

  // ---------------------------------------------------------------------
  // Manage tab: students already in this teacher's class + subject
  // ---------------------------------------------------------------------
  Future<void> _handleBulkDelete() async {
    if (_selectedIds.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDialog(l10n.teacherStudentsDeleteSelectedConfirm(_selectedIds.length));
    if (!confirmed || !mounted) return;
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final count = _selectedIds.length;
      await Future.wait(_selectedIds.map((id) => api.delete('/students/$id')));
      _showMessage(l10n.teacherStudentsDeletedSelected(count));
      setState(() => _selectedIds.clear());
      _refreshAll();
    } catch (e) {
      _showMessage(l10n.teacherStudentsDeleteSomeFailed, error: true);
    }
  }

  Future<void> _handleDeleteOne(String id) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDialog(l10n.teacherStudentsDeleteOneConfirm);
    if (!confirmed || !mounted) return;
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      await api.delete('/students/$id');
      _showMessage(l10n.teacherStudentsDeletedOne);
      _selectedIds.remove(id);
      _refreshAll();
    } catch (e) {
      _showMessage(l10n.teacherStudentsDeleteOneFailed, error: true);
    }
  }

  Future<void> _openEditModal(Map student) async {
    final row = {
      'first_name': student['first_name']?.toString() ?? '',
      'last_name': student['last_name']?.toString() ?? '',
      'phone': student['phone']?.toString() ?? '',
      'password': '',
      'grade': (student['grade'] ?? student['std'])?.toString() ?? '',
      'std': (student['std'] ?? student['grade'])?.toString() ?? '',
      'section': student['section']?.toString() ?? '',
      'roll_number': student['roll_number']?.toString() ?? '',
      'parent_guardian_name': (student['parent_guardian_name'] ?? student['parents_guardian_name'] ?? student['father_name'] ?? student['mother_name'])?.toString() ?? '',
      'father_name': (student['parent_guardian_name'] ?? student['father_name'])?.toString() ?? '',
    };
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentFormSheet(
        mode: 'edit',
        assignedClasses: _assignedClasses,
        initialRows: [row],
        onSubmit: (formRows) async {
          final api = Provider.of<ApiService>(context, listen: false);
          final body = Map<String, dynamic>.from(formRows.first)..remove('password');
          final res = await api.put('/students/${student['id']}', body);
          if (res.statusCode == 200) {
            if (mounted) _showMessage(AppLocalizations.of(context).teacherStudentsUpdated);
            _refreshAll();
            return true;
          }
          if (mounted) _showMessage(AppLocalizations.of(context).teacherStudentsUpdateFailed, error: true);
          return false;
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Import Students tab: pull students already in one of your assigned
  // classes (added by you or another teacher) into your own subject
  // roster. Only ever lists students who don't already have your subject(s)
  // — /students/importable already excludes anyone you've fully added.
  // ---------------------------------------------------------------------
  Future<void> _handleAddSelectedFromImport() async {
    if (_importSelectedIds.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _addingSelected = true);
    final api = Provider.of<ApiService>(context, listen: false);
    final ids = Set<String>.from(_importSelectedIds);
    try {
      await Future.wait(ids.map((id) => api.post('/students/$id/import-subjects', {})));
      _showMessage(l10n.teacherStudentsAddedSelected(ids.length));
      setState(() => _importSelectedIds.clear());
      await _refreshAll();
    } catch (e) {
      _showMessage(l10n.teacherStudentsAddSomeFailed, error: true);
    }
    if (mounted) setState(() => _addingSelected = false);
  }

  // ---------------------------------------------------------------------
  // Add Students tab: create a brand-new student record
  // ---------------------------------------------------------------------
  void _updateSingleForm(String key, String value) {
    setState(() => _singleForm[key] = value);
  }

  Future<void> _handleSingleAddSubmit() async {
    final l10n = AppLocalizations.of(context);
    if (_singleForm['first_name']?.trim().isEmpty ?? true) {
      _showMessage(l10n.teacherStudentsFirstNameRequired, error: true);
      return;
    }
    if (_singleForm['last_name']?.trim().isEmpty ?? true) {
      _showMessage(l10n.teacherStudentsLastNameRequired, error: true);
      return;
    }
    if (_singleForm['phone']?.trim().isEmpty ?? true) {
      _showMessage(l10n.teacherStudentsPhoneRequired, error: true);
      return;
    }
    setState(() => _singleSubmitting = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      _singleForm['std'] = _singleForm['grade'] ?? '';
      _singleForm['father_name'] = _singleForm['parent_guardian_name'] ?? '';
      final res = await api.post('/students', _singleForm);
      if (res.statusCode == 200 || res.statusCode == 201) {
        _showMessage(l10n.teacherStudentsAddedOne(_singleForm['first_name'] ?? '', _singleForm['last_name'] ?? ''));
        final classes = _assignedClasses;
        final defaultClass = classes.isNotEmpty ? classes.first.split('-') : ['', ''];
        setState(() {
          _singleForm = _emptyFormRow(defaultClass[0], defaultClass.length > 1 ? defaultClass[1] : '');
          _singleFormGen++;
        });
        _refreshAll();
      } else {
        _showMessage(l10n.teacherStudentsAddFailed, error: true);
      }
    } catch (e) {
      _showMessage(l10n.teacherStudentsAddFailed, error: true);
    }
    if (mounted) setState(() => _singleSubmitting = false);
  }

  // ---------------------------------------------------------------------
  // Add Students tab: CSV bulk upload
  // ---------------------------------------------------------------------
  // Parsing (flexible header matching: either 'first_name'+'last_name'
  // columns or a single 'name'/'full_name' column) happens server-side via
  // /students/parse-csv, so the app and the website share identical logic.
  Future<void> _pickCsvFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: ['csv', 'xlsx']);
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.first.bytes;
    if (bytes == null) return;

    final api = Provider.of<ApiService>(context, listen: false);
    final l10n = AppLocalizations.of(context);
    try {
      final rows = await api.parseStudentsCsv(bytes, result.files.first.name);
      if (rows.isEmpty) {
        _showMessage(
          l10n.teacherStudentsNoValidRows,
          error: true,
        );
      }
      setState(() {
        _csvRows = rows;
        _csvSelectedRows
          ..clear()
          ..addAll(List.generate(rows.length, (i) => i));
        _csvResults = {};
      });
    } catch (e) {
      _showMessage(l10n.teacherStudentsParseFailed, error: true);
    }
  }

  void _toggleCsvSelectAll() {
    setState(() {
      if (_csvSelectedRows.length == _csvRows.length) {
        _csvSelectedRows.clear();
      } else {
        _csvSelectedRows
          ..clear()
          ..addAll(List.generate(_csvRows.length, (i) => i));
      }
    });
  }

  Future<void> _handleImportCsv() async {
    if (_csvSelectedRows.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _importingCsv = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final sortedIndices = _csvSelectedRows.toList()..sort();
      final allRows = sortedIndices.map((i) => _csvRows[i]).toList();
      final resultsMap = <int, Map<String, dynamic>>{};
      int successCount = 0;
      String? firstError;
      const chunkSize = 10;

      for (int start = 0; start < allRows.length; start += chunkSize) {
        final end = (start + chunkSize > allRows.length) ? allRows.length : start + chunkSize;
        final chunkRows = allRows.sublist(start, end);
        final res = await api.post('/students/bulk', {'students': chunkRows});
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final results = (data['results'] as List);
          for (var j = 0; j < results.length; j++) {
            final r = Map<String, dynamic>.from(results[j] as Map);
            resultsMap[sortedIndices[start + j]] = r;
            if (r['success'] == true) {
              successCount++;
            } else {
              firstError ??= r['error']?.toString();
            }
          }
        } else {
          String reason = 'Import failed (${res.statusCode})';
          try {
            final body = jsonDecode(res.body);
            reason = (body['detail'] ?? body['error'] ?? body['message'] ?? reason).toString();
          } catch (_) {}
          if (mounted) _showMessage(reason, error: true);
          break;
        }
      }

      if (mounted) {
        setState(() => _csvResults = resultsMap);
        if (firstError != null && successCount < allRows.length) {
          _showMessage('Imported $successCount/${allRows.length}. Error: $firstError', error: true);
        } else if (resultsMap.isNotEmpty) {
          _showMessage(l10n.teacherStudentsImportedCount(successCount, allRows.length));
        }
        _refreshAll();
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '').trim();
        _showMessage(msg.isEmpty ? l10n.teacherStudentsBulkImportFailed : msg, error: true);
      }
    }
    if (mounted) setState(() => _importingCsv = false);
  }

  Future<void> _downloadStudentTemplate() async {
    final l10n = AppLocalizations.of(context);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final bytes = await api.downloadBytes('/admin/bulk-import/template?role=student&format=xlsx');
      const name = 'students_import_template.xlsx';
      final u8 = Uint8List.fromList(bytes);

      if (mounted) {
        await DownloadHelper.saveFileLocally(
          context: context,
          bytes: u8,
          fileName: name,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      }
    } catch (e) {
      _showMessage(l10n.adminImportTemplateFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.students),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.teacherStudentsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Row(
                children: [
                  _modeTab(l10n.teacherStudentsTabAdd, 'add'),
                  _modeTab(l10n.teacherStudentsTabManage, 'manage'),
                  _modeTab(l10n.teacherStudentsTabImport, 'import'),
                ],
              ),
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_isError ? AppConstants.error : AppConstants.primary).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_message!, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _isError ? AppConstants.error : AppConstants.primary))),
              ),
            ),
          Expanded(
            child: _viewMode == 'add'
                ? _buildAddTab(l10n)
                : _viewMode == 'manage'
                    ? _buildManageTab(l10n)
                    : _buildImportListTab(l10n),
          ),
        ],
      ),
    );
  }

  Widget _modeTab(String label, String mode) {
    final isActive = _viewMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _viewMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: isActive ? const LinearGradient(colors: [AppConstants.heroGradientStart, AppConstants.heroGradientEnd]) : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant))),
        ),
      ),
    );
  }

  // Students already in this teacher's class + subject — full CRUD.
  Widget _buildManageTab(AppLocalizations l10n) {
    final myStudents = _myStudents;
    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: AppConstants.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(l10n.teacherStudentsClassesLabel(_assignedClasses.join(', ')), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
              ),
              if (_selectedIds.isNotEmpty)
                TextButton.icon(
                  onPressed: _handleBulkDelete,
                  icon: const Icon(Icons.delete_outline, size: 16, color: AppConstants.error),
                  label: Text(l10n.teacherStudentsDeleteCount(_selectedIds.length), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.error))),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loadingRoster || _loadingImportable)
            const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
          else if (myStudents.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
              child: Text(l10n.teacherStudentsNoneInClassSubject, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            )
          else
            ...myStudents.map((s) {
              final id = s['id'].toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                child: Row(
                  children: [
                    Checkbox(value: _selectedIds.contains(id), onChanged: (_) => setState(() => _selectedIds.contains(id) ? _selectedIds.remove(id) : _selectedIds.add(id)), activeColor: AppConstants.primary),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s['full_name']}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          Text(l10n.teacherStudentsRollGradeSubjects(s['roll_number']?.toString() ?? '', s['grade']?.toString() ?? '', s['section']?.toString() ?? '', (s['subjects'] as List?)?.join(', ') ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                          if ((s['added_by'] as String?)?.isNotEmpty == true)
                            Text(l10n.teacherStudentsAddedBySuffix(s['added_by']), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.primary))),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.edit_outlined, size: 18, color: AppConstants.primary), onPressed: () => _openEditModal(s)),
                    IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error), onPressed: () => _handleDeleteOne(id)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // Students in one of your assigned classes who aren't in your subject
  // roster yet — addable, but not editable/deletable (they're not "yours"
  // until added). Grouped by class for readability across multiple
  // assignments.
  Widget _buildImportListTab(AppLocalizations l10n) {
    final Map<String, List<dynamic>> byClass = {};
    for (final s in _importable) {
      final key = '${s['grade']}-${s['section']}';
      byClass.putIfAbsent(key, () => []).add(s);
    }
    final classKeys = byClass.keys.toList()..sort();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: AppConstants.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(l10n.teacherStudentsImportSubtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
              ),
              if (_importSelectedIds.isNotEmpty)
                TextButton.icon(
                  onPressed: _addingSelected ? null : _handleAddSelectedFromImport,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16, color: AppConstants.primary),
                  label: Text(_addingSelected ? l10n.teacherStudentsAdding : l10n.teacherStudentsAddCount(_importSelectedIds.length), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loadingRoster || _loadingImportable)
            const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
          else if (_importable.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
              child: Text(l10n.teacherStudentsNoneToImport, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            )
          else
            ...classKeys.map((key) => _importClassGroup(l10n, key, byClass[key]!)),
        ],
      ),
    );
  }

  Widget _importClassGroup(AppLocalizations l10n, String classKey, List<dynamic> students) {
    final groupIds = students.map((s) => s['id'].toString()).toSet();
    final selectedInGroup = _importSelectedIds.intersection(groupIds);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(l10n.teacherStudentsClassGroupLabel(classKey), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                const Spacer(),
                Checkbox(
                  value: groupIds.isNotEmpty && selectedInGroup.length == groupIds.length,
                  onChanged: (_) => setState(() {
                    if (groupIds.every(_importSelectedIds.contains)) {
                      _importSelectedIds.removeAll(groupIds);
                    } else {
                      _importSelectedIds.addAll(groupIds);
                    }
                  }),
                  activeColor: AppConstants.primary,
                ),
                Text(l10n.teacherStudentsSelectAll, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
              ],
            ),
            ...students.map((s) {
              final id = s['id'].toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                child: Row(
                  children: [
                    Checkbox(value: _importSelectedIds.contains(id), onChanged: (_) => setState(() => _importSelectedIds.contains(id) ? _importSelectedIds.remove(id) : _importSelectedIds.add(id)), activeColor: AppConstants.primary),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s['full_name']}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          Text('${l10n.resultsRollLabel(s['roll_number']?.toString() ?? '')}${(s['added_by'] as String?)?.isNotEmpty == true ? l10n.teacherStudentsAddedBySuffix(s['added_by']) : ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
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

  Widget _buildAddTab(AppLocalizations l10n) {
    return RefreshIndicator(
      onRefresh: _loadRoster,
      color: AppConstants.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.teacherStudentsAddAStudent, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(l10n.teacherStudentsAddAStudentDesc, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                const SizedBox(height: 10),
                _singleField(l10n.teacherStudentsFirstName, 'first_name', required: true),
                _singleField(l10n.teacherStudentsLastName, 'last_name', required: true),
                _singleField(l10n.teacherStudentsPhone, 'phone', required: true),
                _singleField(l10n.teacherStudentsPasswordOptionalDesc, 'password'),
                DropdownButtonFormField<String>(
                  value: () {
                    final classValue = '${_singleForm['grade']}-${_singleForm['section']}';
                    final options = _assignedClasses.isEmpty ? [classValue] : _assignedClasses;
                    return options.contains(classValue) ? classValue : options.first;
                  }(),
                  isExpanded: true,
                  items: (_assignedClasses.isEmpty ? ['${_singleForm['grade']}-${_singleForm['section']}'] : _assignedClasses)
                      .map((c) => DropdownMenuItem(value: c, child: Text('Std $c', overflow: TextOverflow.ellipsis, maxLines: 1)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    final parts = v.split('-');
                    setState(() {
                      _singleForm['grade'] = parts[0];
                      _singleForm['section'] = parts.length > 1 ? parts[1] : '';
                    });
                  },
                  decoration: const InputDecoration(
                    label: Text.rich(TextSpan(text: 'Std / Class', children: [
                      TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                    ])),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
                const SizedBox(height: 8),
                _singleField(l10n.teacherStudentsRollOptional, 'roll_number', required: false),
                _singleField(l10n.teacherStudentsParentGuardian, 'parent_guardian_name'),
                const SizedBox(height: 4),
                ElevatedButton(
                  onPressed: _singleSubmitting ? null : _handleSingleAddSubmit,
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white),
                  child: Text(_singleSubmitting ? l10n.teacherStudentsAdding : l10n.teacherStudentsAddStudentButton),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Container(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.teacherStudentsBulkUploadHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(l10n.teacherStudentsBulkUploadDesc, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickCsvFile,
                        icon: const Icon(Icons.upload_file, size: 16),
                        label: Text(l10n.teacherStudentsChooseCsv, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _downloadStudentTemplate,
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: Text(l10n.adminImportTemplate, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                ),
                if (_csvRows.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(value: _csvSelectedRows.length == _csvRows.length, onChanged: (_) => _toggleCsvSelectAll(), activeColor: AppConstants.primary),
                          Text(l10n.teacherStudentsRowsParsed(_csvRows.length), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: _importingCsv || _csvSelectedRows.isEmpty ? null : _handleImportCsv,
                        style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        child: Text(_importingCsv ? l10n.teacherStudentsImporting : l10n.teacherStudentsImportCount(_csvSelectedRows.length), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                      ),
                    ],
                  ),
                  ...List.generate(_csvRows.length, (idx) {
                    final row = _csvRows[idx];
                    final result = _csvResults[idx];
                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          Checkbox(value: _csvSelectedRows.contains(idx), onChanged: (_) => setState(() => _csvSelectedRows.contains(idx) ? _csvSelectedRows.remove(idx) : _csvSelectedRows.add(idx)), activeColor: AppConstants.primary),
                          Expanded(
                            child: Text(l10n.teacherStudentsRowSummary(row['first_name'] ?? '', row['last_name'] ?? '', row['roll_number'] ?? '', row['grade'] ?? '', row['section'] ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurface))),
                          ),
                          if (result != null)
                            Text(
                              result['success'] == true ? l10n.teacherStudentsRowAdded : l10n.teacherStudentsRowFailed,
                              style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: result['success'] == true ? AppConstants.emerald : AppConstants.error)),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _singleField(String label, String key, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        key: ValueKey('$key-$_singleFormGen'),
        initialValue: _singleForm[key],
        onChanged: (v) => _updateSingleForm(key, v),
        decoration: InputDecoration(
          label: required
              ? Text.rich(TextSpan(text: label, children: const [
                  TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                ]))
              : null,
          labelText: required ? null : label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
      ),
    );
  }
}

class _StudentFormSheet extends StatefulWidget {
  final String mode; // add | edit
  final List<String> assignedClasses;
  final List<Map<String, String>> initialRows;
  final Future<bool> Function(List<Map<String, String>> rows) onSubmit;

  const _StudentFormSheet({
    required this.mode,
    required this.assignedClasses,
    required this.initialRows,
    required this.onSubmit,
  });

  @override
  State<_StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<_StudentFormSheet> {
  late List<Map<String, String>> _rows;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _rows = widget.initialRows.map((r) => Map<String, String>.from(r)).toList();
  }

  void _addRow() {
    final first = widget.assignedClasses.isNotEmpty ? widget.assignedClasses.first.split('-') : ['', ''];
    setState(() => _rows.add(_emptyFormRow(first[0], first.length > 1 ? first[1] : '')));
  }

  void _removeRow(int idx) => setState(() => _rows.removeAt(idx));

  Future<void> _submit() async {
    setState(() => _submitting = true);
    for (final r in _rows) {
      r['std'] = r['grade'] ?? '';
      r['father_name'] = r['parent_guardian_name'] ?? '';
    }
    final ok = await widget.onSubmit(_rows);
    if (mounted) {
      setState(() => _submitting = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.mode == 'edit';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
        decoration: const BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl))),
        child: SafeArea(
          top: false,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
            Text(isEdit ? l10n.teacherStudentsEditStudent : l10n.teacherStudentsAddStudents, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceMd),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: List.generate(_rows.length, (idx) => _rowCard(l10n, idx, isEdit)),
                ),
              ),
            ),
            if (!isEdit) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _addRow,
                icon: const Icon(Icons.add, size: 16, color: AppConstants.primary),
                label: Text(l10n.teacherStudentsAddAnother, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.primary))),
              ),
            ],
            const SizedBox(height: AppConstants.spaceSm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white),
                    child: Text(_submitting ? l10n.teacherStudentsSaving : (isEdit ? l10n.teacherScheduleSaveChanges : l10n.teacherStudentsAddNStudents(_rows.length))),
                  ),
                ),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _rowCard(AppLocalizations l10n, int idx, bool isEdit) {
    final row = _rows[idx];
    final classValue = '${row['grade']}-${row['section']}';
    final classOptions = widget.assignedClasses.isEmpty ? [classValue] : widget.assignedClasses;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_rows.length > 1)
            Align(
              alignment: Alignment.topRight,
              child: IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => _removeRow(idx), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
            ),
          _field(l10n.teacherStudentsFirstName, row, 'first_name', idx),
          _field(l10n.teacherStudentsLastName, row, 'last_name', idx),
          _field(l10n.teacherStudentsPhoneOptional, row, 'phone', idx),
          if (!isEdit) _field(l10n.teacherStudentsPasswordDefaultRoll, row, 'password', idx),
          DropdownButtonFormField<String>(
            value: classOptions.contains(classValue) ? classValue : classOptions.first,
            isExpanded: true,
            items: classOptions.map((c) => DropdownMenuItem(value: c, child: Text('Std $c', overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
            onChanged: (v) {
              if (v == null) return;
              final parts = v.split('-');
              setState(() {
                _rows[idx]['grade'] = parts[0];
                _rows[idx]['section'] = parts.length > 1 ? parts[1] : '';
              });
            },
            decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
          const SizedBox(height: 8),
          _field(l10n.teacherStudentsRollOptional, row, 'roll_number', idx),
          _field(l10n.teacherStudentsParentGuardian, row, 'parent_guardian_name', idx),
        ],
      ),
    );
  }

  Widget _field(String label, Map<String, String> row, String key, int idx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        initialValue: row[key],
        onChanged: (v) => _rows[idx][key] = v,
        decoration: InputDecoration(labelText: label, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
      ),
    );
  }
}
