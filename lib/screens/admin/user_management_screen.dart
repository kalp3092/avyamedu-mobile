import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../utils/download_helper.dart';

const _addNewClassValue = '__add_new_class__';

List<String> _splitCsv(String s) => s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

class UserManagementScreen extends StatefulWidget {
  final String initialTab; // classes | students | teachers

  const UserManagementScreen({super.key, this.initialTab = 'classes'});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late String _tab = widget.initialTab; // classes | students | teachers
  String _search = '';

  List<dynamic> _students = [];
  List<dynamic> _teachers = [];
  List<dynamic> _classes = [];
  bool _loading = false;

  String? _message;
  bool _isError = false;
  bool _isImporting = false;
  String? _importProgress;

  List<String> get _classOptionStrings => _classes.map((c) => '${c['grade']}-${c['section']}').toList();

  static const List<String> _kDefaultSubjects = [
    'General',
    'Mathematics',
    'Science',
    'English',
    'Physics',
    'Chemistry',
    'Biology',
    'Social Science',
    'History',
    'Geography',
    'Computer Science',
    'Hindi',
    'Gujarati',
    'Economics',
    'Accountancy',
    'Business Studies',
    'Physical Education',
    'Art',
    'Music',
    'Environmental Studies',
    'Sanskrit',
  ];

  final Set<String> _customSubjects = {};

  // Subjects taught in this school: standard academic subjects, plus any
  // custom subjects added by admin, plus existing subjects from teachers/students.
  List<String> get _availableSubjects {
    final set = <String>{..._kDefaultSubjects, ..._customSubjects};
    for (final t in _teachers) {
      final subs = t['subjects'] as List?;
      if (subs != null) set.addAll(subs.map((s) => s.toString().trim()).where((s) => s.isNotEmpty));
    }
    for (final s in _students) {
      final subs = s['subjects'] as List?;
      if (subs != null) set.addAll(subs.map((x) => x.toString().trim()).where((x) => x.isNotEmpty));
    }
    final list = set.toList()..sort();
    return list;
  }

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _loadStudents();
    _loadTeachers();
  }

  Future<void> _loadClasses() async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/classes');
      if (res.statusCode == 200 && mounted) {
        setState(() => _classes = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load classes: $e');
    }
  }

  Future<void> _createClass() async {
    final l10n = AppLocalizations.of(context);
    final gradeCtrl = TextEditingController();
    final sectionCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.adminUsersAddClassTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gradeCtrl,
              decoration: InputDecoration(
                label: Text.rich(TextSpan(text: l10n.adminUsersGradeHint, children: const [
                  TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                ])),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: sectionCtrl,
              decoration: InputDecoration(
                label: Text.rich(TextSpan(text: l10n.adminUsersSectionHint, children: const [
                  TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                ])),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () {
              final grade = gradeCtrl.text.trim();
              final section = sectionCtrl.text.trim();
              if (grade.isEmpty || section.isEmpty) return;
              Navigator.pop(ctx, '$grade-$section');
            },
            child: Text(l10n.adminUsersAdd),
          ),
        ],
      ),
    );
    gradeCtrl.dispose();
    sectionCtrl.dispose();
    if (result == null || !mounted) return;
    final parts = result.split('-');
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/classes', {'grade': parts[0], 'section': parts.length > 1 ? parts[1] : ''});
      if (res.statusCode == 200 || res.statusCode == 201) {
        _showMessage(l10n.adminUsersClassAdded(result));
        _loadClasses();
      } else {
        final body = jsonDecode(res.body);
        _showMessage(body['detail']?.toString() ?? l10n.adminUsersAddClassFailed, error: true);
      }
    } catch (e) {
      _showMessage(l10n.adminUsersAddClassFailed, error: true);
    }
  }

  // Admins can delete any class, not just ones they personally created —
  // deleting a class with members permanently deletes its students and
  // unassigns (not deletes) any teacher who taught it. The backend performs
  // the cascade so any client hitting the API gets the same guarantee.
  Future<void> _deleteClass(Map cls) async {
    final l10n = AppLocalizations.of(context);
    final classKey = '${cls['grade']}-${cls['section']}';
    final studentCount = (cls['student_count'] as int?) ?? 0;
    final teacherCount = (cls['teacher_count'] as int?) ?? 0;

    final warnings = <String>[
      if (studentCount > 0) l10n.adminUsersDeleteStudentsWarning(studentCount),
      if (teacherCount > 0) l10n.adminUsersUnassignTeachersWarning(teacherCount),
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.adminUsersDeleteClassTitle),
        content: Text(
          '${l10n.adminUsersDeleteClassPrompt(classKey)}${warnings.isNotEmpty ? '\n\n${warnings.join('\n\n')}' : ''}\n\n${l10n.adminUsersCannotBeUndone}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final api = Provider.of<ApiService>(context, listen: false);
    setState(() => _loading = true);
    try {
      final res = await api.delete('/classes/${cls['id']}');
      if (res.statusCode == 200) {
        _showMessage(l10n.adminUsersClassDeleted(classKey));
        await Future.wait([_loadClasses(), _loadStudents(), _loadTeachers()]);
      } else {
        _showMessage(l10n.adminUsersDeleteClassFailed, error: true);
      }
    } catch (e) {
      _showMessage(l10n.adminUsersDeleteClassFailed, error: true);
    }
    if (mounted) setState(() => _loading = false);
  }

  void _openClassAssignments(Map cls) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ClassAssignmentsSheet(
        cls: cls,
        teachersList: _teachers,
        availableSubjects: _availableSubjects,
        onAddCustomSubject: (s) => setState(() => _customSubjects.add(s)),
        onSaved: () async {
          final l10n = AppLocalizations.of(context);
          _showMessage(l10n.adminUsersAssignmentsSaved);
          await Future.wait([_loadClasses(), _loadStudents(), _loadTeachers()]);
        },
      ),
    );
  }

  Future<void> _loadStudents() async {
    setState(() => _loading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/students');
      if (res.statusCode == 200 && mounted) {
        setState(() => _students = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load students: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadTeachers() async {
    setState(() => _loading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/teachers');
      if (res.statusCode == 200 && mounted) {
        setState(() => _teachers = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load teachers: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showMessage(String msg, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = msg;
      _isError = error;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _message = null);
    });
  }

  Future<Map<String, String>?> _promptTargetClassForImport() async {
    final l10n = AppLocalizations.of(context);
    bool isNewClass = _classes.isEmpty;
    String? selectedClass = _classes.isNotEmpty ? '${_classes.first['grade']}-${_classes.first['section']}' : null;
    final gradeCtrl = TextEditingController();
    final sectionCtrl = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
              title: Row(
                children: [
                  const Icon(Icons.school_outlined, color: AppConstants.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.adminUsersImportTargetTitle,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.adminUsersImportTargetSubtitle,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant, height: 1.35)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Center(child: Text(l10n.adminUsersExistingClass, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
                            selected: !isNewClass,
                            onSelected: _classes.isEmpty ? null : (selected) {
                              if (selected) setDialogState(() => isNewClass = false);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Center(child: Text(l10n.adminUsersCreateNew, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
                            selected: isNewClass,
                            onSelected: (selected) {
                              if (selected) setDialogState(() => isNewClass = true);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!isNewClass) ...[
                      DropdownButtonFormField<String>(
                        value: selectedClass,
                        decoration: InputDecoration(
                          labelText: l10n.adminUsersSelectClass,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: _classes.map<DropdownMenuItem<String>>((cls) {
                          final key = '${cls['grade']}-${cls['section']}';
                          final count = (cls['student_count'] as int?) ?? 0;
                          return DropdownMenuItem<String>(
                            value: key,
                            child: Text(l10n.adminUsersClassStudentsCount(key, count), style: const TextStyle(fontSize: 13)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setDialogState(() => selectedClass = val);
                        },
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: gradeCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.adminUsersGradeHint,
                                hintText: '10',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: sectionCtrl,
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                labelText: l10n.adminUsersSectionHint,
                                hintText: 'A',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton.icon(
                  onPressed: () {
                    String grade = '';
                    String section = '';
                    if (!isNewClass) {
                      if (selectedClass == null || selectedClass!.isEmpty) return;
                      final parts = selectedClass!.split('-');
                      grade = parts[0].trim();
                      section = parts.length > 1 ? parts[1].trim() : '';
                    } else {
                      grade = gradeCtrl.text.trim();
                      section = sectionCtrl.text.trim().toUpperCase();
                      if (grade.isEmpty || section.isEmpty) return;
                    }
                    Navigator.pop(ctx, {'grade': grade, 'section': section});
                  },
                  icon: const Icon(Icons.file_upload_outlined, size: 16),
                  label: Text(l10n.adminUsersChooseFile),
                ),
              ],
            );
          },
        );
      },
    );

    gradeCtrl.dispose();
    sectionCtrl.dispose();
    return result;
  }

  // Imports students or teachers from the fixed template. The server handles a few rows per
  // call, so this loops until it reports no more rows, then shows what was imported and why
  // any rows were skipped.
  Future<void> _pickAndImportUsers() async {
    final role = _tab == 'students' ? 'student' : 'teacher';

    String? targetGrade;
    String? targetSection;

    if (role == 'student') {
      final target = await _promptTargetClassForImport();
      if (target == null) return; // User cancelled
      targetGrade = target['grade'];
      targetSection = target['section'];
    }

    final result = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;

    setState(() {
      _isImporting = true;
      _importProgress = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    final l10n = AppLocalizations.of(context);

    int imported = 0;
    int failed = 0;
    final errors = <Map<String, dynamic>>[];
    try {
      int offset = 0;
      while (true) {
        final res = await api.bulkImportUsers(
          role,
          file.bytes!,
          file.name,
          offset: offset,
          limit: 10,
          targetGrade: targetGrade,
          targetSection: targetSection,
        );
        imported += (res['imported_count'] as num?)?.toInt() ?? 0;
        failed += (res['failed_count'] as num?)?.toInt() ?? 0;
        errors.addAll(((res['errors'] as List?) ?? []).cast<Map<String, dynamic>>());
        final total = (res['total'] as num?)?.toInt() ?? 0;
        final next = res['next_offset'];
        if (mounted) setState(() => _importProgress = l10n.adminImportProgress(next == null ? total : (next as num).toInt(), total));
        if (next == null) break;
        offset = (next as num).toInt();
      }
      if (_tab == 'students') {
        _loadStudents();
        _loadClasses();
      } else {
        _loadTeachers();
        _loadClasses();
      }
      if (mounted) await _showImportResult(imported, failed, errors);
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceFirst('Exception: ', '').trim();
      final msg = raw.isEmpty ? l10n.adminUsersImportFailed : raw;
      if (imported > 0) {
        errors.add({'row': imported + failed + 1, 'name': l10n.adminImportBatchError, 'message': msg});
        await _showImportResult(imported, failed, errors);
      } else {
        _showMessage(msg, error: true);
      }
    }
    if (mounted) setState(() => _isImporting = false);
  }

  Future<void> _showImportResult(int imported, int failed, List<Map<String, dynamic>> errors) {
    final l10n = AppLocalizations.of(context);
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
        title: Text(l10n.adminImportFinished, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.adminImportSummary(imported, failed), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppConstants.primary))),
                const SizedBox(height: 8),
                if (errors.isEmpty)
                  Text(l10n.adminImportNoErrors, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant)))
                else
                  ...errors.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          l10n.adminImportRowError((e['row'] as num?)?.toInt() ?? 0, e['name']?.toString() ?? '', e['message']?.toString() ?? ''),
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.error, height: 1.35)),
                        ),
                      )),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonClose))],
      ),
    );
  }

  // The template has a fixed set of columns; the server rejects files that do not match it.
  Future<void> _downloadTemplate() async {
    final l10n = AppLocalizations.of(context);
    final role = _tab == 'students' ? 'student' : 'teacher';
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final bytes = await api.downloadBytes('/admin/bulk-import/template?role=$role&format=xlsx');
      final name = _tab == 'students' ? 'students_import_template.xlsx' : 'teachers_import_template.xlsx';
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

  Widget _importActions(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceSm),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isImporting ? null : _pickAndImportUsers,
              icon: _isImporting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.primary))
                  : const Icon(Icons.upload_file_rounded, size: 18),
              label: Text(_isImporting ? (_importProgress ?? '…') : l10n.adminImportButton, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isImporting ? null : _downloadTemplate,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(l10n.adminImportTemplate, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(String name) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.adminUsersConfirmDeleteTitle),
        content: Text(l10n.adminUsersConfirmDeleteBody(name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error))),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _deleteStudent(Map s) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmDelete(s['full_name']?.toString() ?? l10n.adminUsersThisStudent)) return;
    if (!mounted) return;
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.delete('/students/${s['id']}');
      if (res.statusCode == 200) {
        _showMessage(l10n.teacherStudentsDeletedOne);
        _loadStudents();
        _loadClasses();
      } else {
        _showMessage(l10n.teacherStudentsDeleteOneFailed, error: true);
      }
    } catch (e) {
      _showMessage(l10n.teacherStudentsDeleteOneFailed, error: true);
    }
  }

  Future<void> _deleteTeacher(Map t) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmDelete(t['full_name']?.toString() ?? l10n.adminUsersThisTeacher)) return;
    if (!mounted) return;
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.delete('/teachers/${t['id']}');
      if (res.statusCode == 200) {
        _showMessage(l10n.adminUsersTeacherDeleted);
        _loadTeachers();
        _loadClasses();
      } else {
        _showMessage(l10n.adminUsersDeleteTeacherFailed, error: true);
      }
    } catch (e) {
      _showMessage(l10n.adminUsersDeleteTeacherFailed, error: true);
    }
  }

  Future<void> _openStudentForm({Map? student}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentFormSheet(
        student: student,
        classOptions: _classOptionStrings,
        availableSubjects: _availableSubjects,
        teachersList: _teachers,
        onSubmit: (fields, credentials) async {
          final api = Provider.of<ApiService>(context, listen: false);
          final l10n = AppLocalizations.of(context);
          try {
            if (student == null) {
              final res = await api.post('/students', fields);
              if (res.statusCode != 200 && res.statusCode != 201) {
                final body = jsonDecode(res.body);
                _showMessage(body['detail']?.toString() ?? l10n.teacherStudentsAddFailed, error: true);
                return false;
              }
            } else {
              final res = await api.put('/students/${student['id']}', fields);
              if (res.statusCode != 200) {
                final body = jsonDecode(res.body);
                _showMessage(body['detail']?.toString() ?? l10n.teacherStudentsUpdateFailed, error: true);
                return false;
              }
              if (credentials.isNotEmpty) {
                final credRes = await api.put('/admin/users/${student['user_id']}/credentials', credentials);
                if (credRes.statusCode != 200) {
                  final body = jsonDecode(credRes.body);
                  _showMessage(body['detail']?.toString() ?? l10n.adminUsersUpdateCredentialsFailed, error: true);
                  return false;
                }
              }
            }
            _showMessage(student == null ? l10n.adminUsersStudentAdded : l10n.teacherStudentsUpdated);
            _loadStudents();
            _loadClasses();
            return true;
          } catch (e) {
            _showMessage(l10n.adminUsersSomethingWentWrong, error: true);
            return false;
          }
        },
      ),
    );
  }

  Future<void> _openTeacherForm({Map? teacher}) async {
    // Prefill "subjects taught per class" from the real assignment rows,
    // instead of assuming every department subject applies to every
    // lecturing class.
    Map<String, List<String>> initialClassSubjects = {};
    if (teacher != null) {
      final api = Provider.of<ApiService>(context, listen: false);
      try {
        final res = await api.get('/teacher-assignments', params: {'teacher_id': teacher['id'].toString()});
        if (res.statusCode == 200) {
          final rows = jsonDecode(res.body) as List;
          for (final row in rows) {
            final key = row['class_key'].toString();
            initialClassSubjects.putIfAbsent(key, () => []).add(row['subject'].toString());
          }
        }
      } catch (e) {
        print('Failed to load class-subject assignments: $e');
      }
    }
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TeacherFormSheet(
        teacher: teacher,
        classOptions: _classOptionStrings,
        availableSubjects: _availableSubjects,
        initialClassSubjects: initialClassSubjects,
        onSubjectAdded: (newSub) {
          setState(() {
            _customSubjects.add(newSub);
          });
        },
        onSubmit: (fields, credentials, classSubjects, originalClasses) async {
          final api = Provider.of<ApiService>(context, listen: false);
          final l10n = AppLocalizations.of(context);
          try {
            String? teacherId;
            if (teacher == null) {
              final res = await api.post('/teachers', fields);
              if (res.statusCode != 200 && res.statusCode != 201) {
                final body = jsonDecode(res.body);
                _showMessage(body['detail']?.toString() ?? l10n.adminUsersAddTeacherFailed, error: true);
                return false;
              }
              final body = jsonDecode(res.body);
              teacherId = body['id']?.toString();
            } else {
              teacherId = teacher['id']?.toString();
              final res = await api.put('/teachers/${teacher['id']}', fields);
              if (res.statusCode != 200) {
                final body = jsonDecode(res.body);
                _showMessage(body['detail']?.toString() ?? l10n.adminUsersUpdateTeacherFailed, error: true);
                return false;
              }
              if (credentials.isNotEmpty) {
                final credRes = await api.put('/admin/users/${teacher['user_id']}/credentials', credentials);
                if (credRes.statusCode != 200) {
                  final body = jsonDecode(credRes.body);
                  _showMessage(body['detail']?.toString() ?? l10n.adminUsersUpdateCredentialsFailed, error: true);
                  return false;
                }
              }
            }

            // Sync per-class subject assignments: clear rows for any class
            // that was removed, then set the current subject list for each
            // remaining lecturing class.
            if (teacherId != null) {
              final currentClasses = classSubjects.keys.toSet();
              for (final cls in originalClasses.where((c) => !currentClasses.contains(c))) {
                await api.put('/teacher-assignments/$teacherId/$cls', {'subjects': <String>[], 'remove_class': true});
              }
              for (final entry in classSubjects.entries) {
                await api.put('/teacher-assignments/$teacherId/${entry.key}', {'subjects': entry.value});
              }
            }

            _showMessage(teacher == null ? l10n.adminUsersTeacherAdded : l10n.adminUsersTeacherUpdated);
            _loadTeachers();
            _loadClasses();
            return true;
          } catch (e) {
            _showMessage(l10n.adminUsersSomethingWentWrong, error: true);
            return false;
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filteredStudents = _students.where((s) {
      final q = _search.toLowerCase();
      return q.isEmpty ||
          (s['full_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['roll_number']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
    final filteredTeachers = _teachers.where((t) {
      final q = _search.toLowerCase();
      final matchesSubjects = (t['subjects'] as List?)?.any((s) => s.toString().toLowerCase().contains(q)) ?? false;
      return q.isEmpty ||
          (t['full_name']?.toString().toLowerCase().contains(q) ?? false) ||
          matchesSubjects;
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.users),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.adminUsersTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, AppConstants.spaceMd, AppConstants.spaceMd, 0),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Row(
                children: [
                  _tabButton(l10n.adminUsersTabClasses(_classes.length), 'classes'),
                  _tabButton(l10n.adminUsersTabStudents(_students.length), 'students'),
                  _tabButton(l10n.adminUsersTabTeachers(_teachers.length), 'teachers'),
                ],
              ),
            ),
          ),
          if (_tab != 'classes') ...[
            const SizedBox(height: AppConstants.spaceMd),
            _importActions(l10n),
          ],
          if (_tab != 'classes')
            Padding(
              padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceMd),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: _tab == 'students' ? l10n.adminUsersSearchStudentsHint : l10n.adminUsersSearchTeachersHint,
                  prefixIcon: const Icon(Icons.search, size: 20, color: AppConstants.outline),
                  filled: true,
                  fillColor: AppConstants.surfaceContainerLowest,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusFull), borderSide: BorderSide.none),
                ),
              ),
            )
          else
            const SizedBox(height: AppConstants.spaceMd),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: (_isError ? AppConstants.error : AppConstants.primary).withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                child: Text(_message!, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _isError ? AppConstants.error : AppConstants.primary))),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _tab == 'classes' ? _loadClasses : (_tab == 'students' ? _loadStudents : _loadTeachers),
              color: AppConstants.primary,
              child: _loading && _students.isEmpty && _teachers.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                  : _tab == 'classes'
                      ? _classesList(l10n)
                      : _tab == 'students'
                          ? _studentList(l10n, filteredStudents)
                          : _teacherList(l10n, filteredTeachers),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tab == 'classes'
            ? _createClass
            : _tab == 'students'
                ? () => _openStudentForm()
                : () => _openTeacherForm(),
        backgroundColor: AppConstants.primary,
        icon: Icon(_tab == 'classes' ? Icons.add_circle_outline : Icons.person_add_alt_1, color: Colors.white),
        label: Text(
          _tab == 'classes' ? l10n.adminUsersAddClass : (_tab == 'students' ? l10n.teacherStudentsAddStudentButton : l10n.adminUsersAddTeacher),
          style: GoogleFonts.inter(textStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
      ),
    );
  }

  Widget _tabButton(String label, String value) {
    final isActive = _tab == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(color: isActive ? AppConstants.primary : Colors.transparent, borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.center,
          child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant))),
        ),
      ),
    );
  }

  Widget _classesList(AppLocalizations l10n) {
    if (_classes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [_emptyState(l10n.adminUsersNoClassesYet)],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
      itemCount: _classes.length,
      itemBuilder: (context, index) {
        final cls = _classes[index];
        final classKey = '${cls['grade']}-${cls['section']}';
        final studentCount = (cls['student_count'] as int?) ?? 0;
        final teacherCount = (cls['teacher_count'] as int?) ?? 0;
        final subjectCount = (cls['subject_count'] as int?) ?? 0;
        final assignments = (cls['assignments'] as List?) ?? [];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                    child: Text(classKey, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.studyMaterialClassLabel(classKey), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.groups_rounded, size: 13, color: AppConstants.onSurfaceVariant),
                                const SizedBox(width: 3),
                                Text(l10n.adminUsersStudentsCountSuffix(studentCount), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.badge_rounded, size: 13, color: AppConstants.onSurfaceVariant),
                                const SizedBox(width: 3),
                                Text(l10n.adminUsersTeachersCountSuffix(teacherCount), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.menu_book_rounded, size: 13, color: AppConstants.onSurfaceVariant),
                                const SizedBox(width: 3),
                                Text(l10n.adminUsersSubjectsCountSuffix(subjectCount), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.menu_book_outlined, size: 18, color: AppConstants.primary),
                    tooltip: l10n.adminUsersAssignSubjectsTeachers,
                    onPressed: () => _openClassAssignments(cls),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error), onPressed: () => _deleteClass(cls)),
                ],
              ),
              if ((cls['class_teacher_name']?.toString().trim() ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppConstants.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_outline, size: 13, color: AppConstants.primary),
                      const SizedBox(width: 4),
                      Text(
                        'Class Teacher: ${cls['class_teacher_name']}',
                        style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.primary)),
                      ),
                    ],
                  ),
                ),
              ],
              if (assignments.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...assignments.take(4).map((a) {
                      final sub = a['subject']?.toString() ?? '';
                      final tName = a['teacher_name']?.toString() ?? '';
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tName.isNotEmpty ? '$sub • $tName' : sub,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                        ),
                      );
                    }),
                    if (assignments.length > 4)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+${assignments.length - 4}',
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _studentList(AppLocalizations l10n, List filtered) {
    if (filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [_emptyState(l10n.adminUsersNoStudentsFound)],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final s = filtered[index];
        final addedBy = s['added_by']?.toString();
        return _userCard(
          name: s['full_name']?.toString() ?? '',
          subtitle: '${l10n.resultsRollLabel(s['roll_number']?.toString() ?? '-')} • ${l10n.studyMaterialClassLabel('${s['grade']}-${s['section']}')}'
              '${addedBy != null ? l10n.teacherStudentsAddedBySuffix(addedBy) : ''}',
          avatar: s['avatar']?.toString(),
          onEdit: () => _openStudentForm(student: s),
          onDelete: () => _deleteStudent(s),
        );
      },
    );
  }

  Widget _teacherList(AppLocalizations l10n, List filtered) {
    if (filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [_emptyState(l10n.adminUsersNoTeachersFound)],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 90),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final t = filtered[index];
        final assigned = (t['assigned_classes'] as List?)?.join(', ') ?? '';
        final subs = (t['subjects'] as List? ?? []).map((e) => e.toString().trim()).where((s) => s.isNotEmpty).join(', ');
        return _userCard(
          name: t['full_name']?.toString() ?? '',
          subtitle: '${subs.isNotEmpty ? subs : l10n.adminUsersFacultyFallback}${assigned.isNotEmpty ? ' • $assigned' : ''}',
          avatar: t['avatar']?.toString(),
          onEdit: () => _openTeacherForm(teacher: t),
          onDelete: () => _deleteTeacher(t),
        );
      },
    );
  }

  Widget _emptyState(String msg) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      margin: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
      child: Text(msg, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
    );
  }

  Widget _userCard({required String name, required String subtitle, String? avatar, required VoidCallback onEdit, required VoidCallback onDelete}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppConstants.primary.withOpacity(0.08),
            backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar == null || avatar.isEmpty
                ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold))
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(subtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 18, color: AppConstants.primary), onPressed: onEdit),
          IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.error), onPressed: onDelete),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Student add/edit form
// ---------------------------------------------------------------------------
class _StudentFormSheet extends StatefulWidget {
  final Map? student; // null = add mode
  final List<String> classOptions;
  final List<String> availableSubjects;
  final List<dynamic> teachersList;
  final Future<bool> Function(Map<String, dynamic> fields, Map<String, dynamic> credentials) onSubmit;

  const _StudentFormSheet({
    this.student,
    this.classOptions = const [],
    this.availableSubjects = const [],
    this.teachersList = const [],
    required this.onSubmit,
  });

  @override
  State<_StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<_StudentFormSheet> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _rollNumber = TextEditingController();
  final _parentGuardianName = TextEditingController();
  late List<String> _classChoices = List.of(widget.classOptions);
  late String _classValue = _classChoices.isNotEmpty ? _classChoices.first : _addNewClassValue;
  bool _submitting = false;

  // Enrolled subjects + which real, class-assigned teacher mentors each one
  // — mirrors the web admin's "Enrolled Subjects & Mentors" picker.
  Set<String> _selectedSubjects = {};
  Map<String, String> _subjectTeachers = {};
  List<dynamic> _classAssignments = [];

  bool get _isEdit => widget.student != null;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    if (s != null) {
      _firstName.text = s['first_name']?.toString() ?? '';
      _lastName.text = s['last_name']?.toString() ?? '';
      _phone.text = s['phone']?.toString() ?? '';
      _rollNumber.text = s['roll_number']?.toString() ?? '';
      _parentGuardianName.text = (s['parent_guardian_name'] ?? s['parents_guardian_name'] ?? s['father_name'] ?? s['mother_name'])?.toString() ?? '';
      _selectedSubjects = {...(s['subjects'] as List? ?? []).map((e) => e.toString())};
      final st = s['subject_teachers'];
      if (st is Map) {
        _subjectTeachers = st.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
      final cls = '${s['grade'] ?? s['std']}-${s['section']}';
      if (!_classChoices.contains(cls)) _classChoices = [..._classChoices, cls];
      _classValue = cls;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadClassAssignments());
  }

  // Which real TeacherAssignment rows exist for the currently selected
  // class — used to only offer mentors actually assigned to teach a given
  // subject in this exact class.
  Future<void> _loadClassAssignments() async {
    if (_classValue == _addNewClassValue || _classValue.isEmpty || !mounted) return;
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/teacher-assignments', params: {'class_key': _classValue});
      if (res.statusCode == 200 && mounted) {
        setState(() => _classAssignments = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load eligible mentors for class: $e');
    }
  }

  List<dynamic> _eligibleTeachersFor(String subject) {
    final docIds = _classAssignments.where((a) => a['subject'] == subject).map((a) => a['teacher_id']).toSet();
    return widget.teachersList.where((t) => docIds.contains(t['id'])).toList();
  }

  void _toggleSubject(String sub) {
    setState(() {
      if (_selectedSubjects.contains(sub)) {
        _selectedSubjects.remove(sub);
        _subjectTeachers.remove(sub);
      } else {
        _selectedSubjects.add(sub);
      }
    });
  }

  // Grade/section are free-text on the backend, so the dropdown is just a
  // convenience list of known classes; this lets admins create a class that
  // isn't in that list yet (e.g. a brand-new section) instead of being stuck.
  Future<void> _promptAddClass() async {
    final l10n = AppLocalizations.of(context);
    final gradeCtrl = TextEditingController();
    final sectionCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.adminUsersAddClassTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gradeCtrl,
              decoration: InputDecoration(
                label: Text.rich(TextSpan(text: l10n.adminUsersGradeHint, children: const [
                  TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                ])),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: sectionCtrl,
              decoration: InputDecoration(
                label: Text(l10n.adminUsersSectionHint),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () {
              final grade = gradeCtrl.text.trim();
              final section = sectionCtrl.text.trim();
              if (grade.isEmpty) return;
              Navigator.pop(ctx, section.isNotEmpty ? '$grade-$section' : grade);
            },
            child: Text(l10n.adminUsersAdd),
          ),
        ],
      ),
    );
    gradeCtrl.dispose();
    sectionCtrl.dispose();
    if (result == null || !mounted) return;
    final parts = result.split('-');
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.post('/classes', {'grade': parts[0], 'section': parts.length > 1 ? parts[1] : ''});
      if (res.statusCode != 200 && res.statusCode != 201 && mounted) {
        final body = jsonDecode(res.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(body['detail']?.toString() ?? l10n.adminUsersAddClassFailed)));
        return;
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersAddClassFailed)));
      return;
    }
    if (mounted) {
      setState(() {
        if (!_classChoices.contains(result)) _classChoices = [..._classChoices, result];
        _classValue = result;
      });
      _loadClassAssignments();
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _password.dispose();
    _rollNumber.dispose();
    _parentGuardianName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_firstName.text.trim().isEmpty || _lastName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersFirstLastRequired)));
      return;
    }
    if (!_isEdit && _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherStudentsPhoneRequired)));
      return;
    }
    if (_classValue == _addNewClassValue || _classValue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersSelectAddClassFirst)));
      return;
    }
    setState(() => _submitting = true);
    final parts = _classValue.split('-');
    final grade = parts[0];
    final section = parts.length > 1 ? parts[1] : '';
    final rollNumber = _rollNumber.text.trim();
    final parentName = _parentGuardianName.text.trim();
    final subjectTeachersPayload = {
      for (final sub in _selectedSubjects)
        if ((_subjectTeachers[sub] ?? '').isNotEmpty) sub: _subjectTeachers[sub]!
    };

    final Map<String, dynamic> fields;
    final Map<String, dynamic> credentials = {};

    if (_isEdit) {
      fields = {
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'grade': grade,
        'std': grade,
        'section': section,
        'roll_number': rollNumber,
        'parent_guardian_name': parentName,
        'parents_guardian_name': parentName,
        'father_name': parentName,
        'subjects': _selectedSubjects.toList(),
        'subject_teachers': subjectTeachersPayload,
      };
      if (_phone.text.trim().isNotEmpty) credentials['phone'] = _phone.text.trim();
      if (_password.text.trim().isNotEmpty) credentials['password'] = _password.text.trim();
    } else {
      fields = {
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'password': _password.text.trim().isEmpty ? null : _password.text.trim(),
        'grade': grade,
        'std': grade,
        'section': section,
        'roll_number': rollNumber,
        'parent_guardian_name': parentName,
        'parents_guardian_name': parentName,
        'father_name': parentName,
        'subjects': _selectedSubjects.toList(),
        'subject_teachers': subjectTeachersPayload,
      };
    }

    final ok = await widget.onSubmit(fields, credentials);
    if (mounted) {
      setState(() => _submitting = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
        decoration: const BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl))),
        child: SafeArea(
          top: false,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
            Text(_isEdit ? l10n.teacherStudentsEditStudent : l10n.teacherStudentsAddStudentButton, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceMd),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _field(l10n.teacherStudentsFirstName, _firstName, required: true),
                    _field(l10n.teacherStudentsLastName, _lastName, required: true),
                    _field(l10n.teacherStudentsPhone, _phone, keyboardType: TextInputType.phone, required: !_isEdit),
                    if (!_isEdit) _field(l10n.teacherStudentsPasswordOptionalDesc, _password),
                    if (_isEdit) _field(l10n.adminUsersNewPasswordHint, _password, obscure: true),
                    DropdownButtonFormField<String>(
                      value: _classValue,
                      isExpanded: true,
                      items: [
                        ..._classChoices.map((c) => DropdownMenuItem(value: c, child: Text(l10n.adminUsersStdPrefix(c), overflow: TextOverflow.ellipsis, maxLines: 1))),
                        DropdownMenuItem(
                          value: _addNewClassValue,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add_circle_outline, size: 16, color: AppConstants.primary),
                              const SizedBox(width: 6),
                              Text(l10n.adminUsersAddClassTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == _addNewClassValue) {
                          // Defer to the next frame: calling showDialog synchronously
                          // here races the dropdown's own menu route as it closes,
                          // which trips the framework's "_dependents.isEmpty" assertion.
                          WidgetsBinding.instance.addPostFrameCallback((_) => _promptAddClass());
                        } else if (v != null) {
                          setState(() => _classValue = v);
                          _loadClassAssignments();
                        }
                      },
                      decoration: InputDecoration(
                        label: Text.rich(TextSpan(text: l10n.adminUsersStdClassLabel, children: const [
                          TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                        ])),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _field(l10n.teacherStudentsRollOptional, _rollNumber, required: false),
                    _enrolledSubjectsSection(l10n),
                    _field(l10n.teacherStudentsParentGuardian, _parentGuardianName),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel))),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white),
                    child: Text(_submitting ? l10n.teacherStudentsSaving : (_isEdit ? l10n.teacherScheduleSaveChanges : l10n.teacherStudentsAddStudentButton)),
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

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboardType, bool obscure = false, bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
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

  Widget _enrolledSubjectsSection(AppLocalizations l10n) {
    if (widget.availableSubjects.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.adminUsersEnrolledSubjectsMentors, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
          const SizedBox(height: 6),
          ...widget.availableSubjects.map((sub) {
            final isEnrolled = _selectedSubjects.contains(sub);
            final eligible = _eligibleTeachersFor(sub);
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: isEnrolled,
                    onChanged: (_) => _toggleSubject(sub),
                    title: Text(sub, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                  ),
                  if (isEnrolled)
                    Padding(
                      padding: const EdgeInsets.only(left: 32, right: 8, bottom: 6),
                      child: eligible.isEmpty
                          ? Text(l10n.adminUsersNoMentorAssigned(sub), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontStyle: FontStyle.italic, color: AppConstants.onSurfaceVariant)))
                          : DropdownButtonFormField<String>(
                              value: (_subjectTeachers[sub]?.isNotEmpty ?? false) && eligible.any((t) => t['user_id'] == _subjectTeachers[sub])
                                  ? _subjectTeachers[sub]
                                  : null,
                              isExpanded: true,
                              hint: Text(l10n.adminUsersAssignTeacherHint, style: const TextStyle(fontSize: 11)),
                              items: eligible
                                  .map((t) => DropdownMenuItem<String>(value: t['user_id'].toString(), child: Text(t['full_name']?.toString() ?? '', style: const TextStyle(fontSize: 11))))
                                  .toList(),
                              onChanged: (v) => setState(() => _subjectTeachers[sub] = v ?? ''),
                              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                            ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Teacher add/edit form
// ---------------------------------------------------------------------------
class _TeacherFormSheet extends StatefulWidget {
  final Map? teacher; // null = add mode
  final List<String> classOptions;
  final List<String> availableSubjects;
  final Map<String, List<String>> initialClassSubjects;
  final void Function(String newSubject)? onSubjectAdded;
  final Future<bool> Function(
    Map<String, dynamic> fields,
    Map<String, dynamic> credentials,
    Map<String, List<String>> classSubjects,
    List<String> originalAssignedClasses,
  ) onSubmit;

  const _TeacherFormSheet({
    this.teacher,
    this.classOptions = const [],
    this.availableSubjects = const [],
    this.initialClassSubjects = const {},
    this.onSubjectAdded,
    required this.onSubmit,
  });

  @override
  State<_TeacherFormSheet> createState() => _TeacherFormSheetState();
}

class _TeacherFormSheetState extends State<_TeacherFormSheet> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _qualifications = TextEditingController();
  final _newSubject = TextEditingController();
  bool _submitting = false;

  late List<String> _subjectsOptions;
  Set<String> _selectedSubjects = {};
  Set<String> _selectedClasses = {};
  Map<String, Set<String>> _classSubjects = {};
  List<String> _originalAssignedClasses = [];

  bool get _isEdit => widget.teacher != null;

  @override
  void initState() {
    super.initState();
    final t = widget.teacher;
    if (t != null) {
      _firstName.text = t['first_name']?.toString() ?? '';
      _lastName.text = t['last_name']?.toString() ?? '';
      _email.text = t['email']?.toString() ?? '';
      _phone.text = t['phone']?.toString() ?? '';
      _qualifications.text = (t['qualifications'] as List?)?.join(', ') ?? '';
      _selectedSubjects = {...(t['subjects'] as List? ?? []).map((e) => e.toString().trim()).where((s) => s.isNotEmpty)};
      _selectedClasses = {...(t['assigned_classes'] as List? ?? []).map((e) => e.toString())};
      _originalAssignedClasses = _selectedClasses.toList();
      _classSubjects = widget.initialClassSubjects.map((k, v) => MapEntry(k, {...v}));
    }
    final combined = <String>{...widget.availableSubjects, ..._selectedSubjects};
    _subjectsOptions = combined.toList()..sort();
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _qualifications.dispose();
    _newSubject.dispose();
    super.dispose();
  }

  void _addCustomSubject(String raw) {
    final sub = raw.trim();
    if (sub.isEmpty) return;
    setState(() {
      if (!_subjectsOptions.any((s) => s.toLowerCase() == sub.toLowerCase())) {
        _subjectsOptions.add(sub);
        _subjectsOptions.sort();
      }
      final canonical = _subjectsOptions.firstWhere(
        (s) => s.toLowerCase() == sub.toLowerCase(),
        orElse: () => sub,
      );
      _selectedSubjects.add(canonical);
      for (final cls in _selectedClasses) {
        final set = _classSubjects.putIfAbsent(cls, () => {});
        set.add(canonical);
      }
    });
    widget.onSubjectAdded?.call(sub);
  }

  Future<void> _promptAddSubject() async {
    _newSubject.clear();
    final l10n = AppLocalizations.of(context);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          l10n.adminUsersAddSubjectTitle,
          style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.adminUsersAddSubjectPrompt,
              style: GoogleFonts.inter(fontSize: 12.5, color: AppConstants.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newSubject,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.adminUsersSubjectNameLabel,
                hintText: l10n.adminUsersSubjectNameLabel,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonCancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, _newSubject.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(l10n.adminUsersAddAndAssign),
          ),
        ],
      ),
    );
    if (res != null && res.trim().isNotEmpty) {
      _addCustomSubject(res);
    }
  }

  void _toggleSubject(String sub) {
    setState(() {
      if (_selectedSubjects.contains(sub)) {
        _selectedSubjects.remove(sub);
        for (final set in _classSubjects.values) {
          set.remove(sub);
        }
      } else {
        _selectedSubjects.add(sub);
        for (final cls in _selectedClasses) {
          final set = _classSubjects.putIfAbsent(cls, () => {});
          set.add(sub);
        }
      }
    });
  }

  void _toggleClass(String cls) {
    setState(() {
      if (_selectedClasses.contains(cls)) {
        _selectedClasses.remove(cls);
      } else {
        _selectedClasses.add(cls);
        final set = _classSubjects.putIfAbsent(cls, () => {});
        set.addAll(_selectedSubjects);
      }
    });
  }

  void _toggleClassSubject(String cls, String sub) {
    setState(() {
      final set = _classSubjects.putIfAbsent(cls, () => {});
      if (set.contains(sub)) {
        set.remove(sub);
      } else {
        set.add(sub);
      }
    });
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_firstName.text.trim().isEmpty || _lastName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersFirstLastRequired)));
      return;
    }
    final emailText = _email.text.trim();
    if (emailText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersEmailRequired)));
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(emailText)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.applyEmailInvalid)));
      return;
    }
    if (!_isEdit && _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.teacherStudentsPhoneRequired)));
      return;
    }
    if (!_isEdit && _password.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminUsersPasswordRequiredNewTeacher)));
      return;
    }
    setState(() => _submitting = true);

    final Map<String, dynamic> fields;
    final Map<String, dynamic> credentials = {};

    if (_isEdit) {
      fields = {
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'email': emailText,
        'subjects': _selectedSubjects.toList(),
        'assigned_classes': _selectedClasses.toList(),
        'qualifications': _splitCsv(_qualifications.text),
      };
      credentials['email'] = emailText;
      if (_phone.text.trim().isNotEmpty) credentials['phone'] = _phone.text.trim();
      if (_password.text.trim().isNotEmpty) credentials['password'] = _password.text.trim();
    } else {
      fields = {
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'email': emailText,
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'password': _password.text.trim(),
        'subjects': _selectedSubjects.toList(),
        'assigned_classes': _selectedClasses.toList(),
        'qualifications': _splitCsv(_qualifications.text),
      };
    }

    final classSubjectsPayload = {
      for (final cls in _selectedClasses) cls: (_classSubjects[cls] ?? <String>{}).toList()
    };

    final ok = await widget.onSubmit(fields, credentials, classSubjectsPayload, _originalAssignedClasses);
    if (mounted) {
      setState(() => _submitting = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
        decoration: const BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl))),
        child: SafeArea(
          top: false,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
            Text(_isEdit ? l10n.adminUsersEditTeacher : l10n.adminUsersAddTeacher, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceMd),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _field(l10n.teacherStudentsFirstName, _firstName, required: true),
                    _field(l10n.teacherStudentsLastName, _lastName, required: true),
                    _field(l10n.profileEmail, _email, keyboardType: TextInputType.emailAddress, required: true),
                    _field(l10n.teacherStudentsPhone, _phone, keyboardType: TextInputType.phone, required: !_isEdit),
                    if (!_isEdit) _field(l10n.adminUsersPasswordLabel, _password, obscure: true, required: true),
                    if (_isEdit) _field(l10n.adminUsersNewPasswordHint, _password, obscure: true),
                    _pickerSection(
                      label: l10n.adminUsersDepartmentSubjects,
                      options: _subjectsOptions,
                      selected: _selectedSubjects,
                      onToggle: _toggleSubject,
                      emptyHint: l10n.adminUsersNoSubjectsHint,
                      action: InkWell(
                        onTap: _promptAddSubject,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add_circle_outline_rounded, size: 14, color: AppConstants.primary),
                              const SizedBox(width: 4),
                              Text(
                                l10n.adminUsersAddSubjectChip,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppConstants.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      onAddPressed: _promptAddSubject,
                      addButtonLabel: l10n.adminUsersAddSubjectTitle,
                    ),
                    _pickerSection(
                      label: l10n.adminUsersLecturingClasses,
                      options: widget.classOptions,
                      selected: _selectedClasses,
                      onToggle: _toggleClass,
                      required: false,
                      emptyHint: l10n.adminUsersNoClassesHint,
                    ),
                    if (_selectedClasses.isNotEmpty) _classSubjectsSection(l10n),
                    _field(l10n.adminUsersQualificationsLabel, _qualifications),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel))),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white),
                    child: Text(_submitting ? l10n.teacherStudentsSaving : (_isEdit ? l10n.teacherScheduleSaveChanges : l10n.adminUsersAddTeacher)),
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

  Widget _pickerSection({
    required String label,
    required List<String> options,
    required Set<String> selected,
    required void Function(String) onToggle,
    bool required = false,
    String emptyHint = '',
    Widget? action,
    VoidCallback? onAddPressed,
    String? addButtonLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(TextSpan(text: label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)), children: [
                if (required) const TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
              ])),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 6),
          if (options.isEmpty && onAddPressed == null)
            Text(emptyHint, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppConstants.onSurfaceVariant)))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...options.map((opt) {
                  final isSelected = selected.contains(opt);
                  return GestureDetector(
                    onTap: () => onToggle(opt),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? AppConstants.primary : AppConstants.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? AppConstants.primary : AppConstants.outlineVariant.withOpacity(0.4)),
                      ),
                      child: Text(opt, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppConstants.onSurface))),
                    ),
                  );
                }),
                if (onAddPressed != null)
                  GestureDetector(
                    onTap: onAddPressed,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryContainer.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppConstants.primary.withOpacity(0.6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, size: 13, color: AppConstants.primary),
                          const SizedBox(width: 3),
                          Text(
                            addButtonLabel ?? '',
                            style: GoogleFonts.inter(
                              textStyle: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: AppConstants.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _classSubjectsSection(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.adminUsersSubjectsTaughtPerClass, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
          const SizedBox(height: 6),
          ..._selectedClasses.map((cls) {
            final taught = _classSubjects[cls] ?? {};
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.studyMaterialClassLabel(cls), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  const SizedBox(height: 4),
                  if (_selectedSubjects.isEmpty)
                    Text(l10n.adminUsersPickSubjectsFirst, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontStyle: FontStyle.italic, color: AppConstants.onSurfaceVariant)))
                  else
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: _selectedSubjects.map((sub) {
                        final isTaughtHere = taught.contains(sub);
                        return GestureDetector(
                          onTap: () => _toggleClassSubject(cls, sub),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: isTaughtHere ? AppConstants.emerald : AppConstants.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: isTaughtHere ? AppConstants.emerald : AppConstants.outlineVariant.withOpacity(0.4)),
                            ),
                            child: Text(sub, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: isTaughtHere ? Colors.white : AppConstants.onSurface))),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboardType, bool obscure = false, bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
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

class _ClassAssignmentsSheet extends StatefulWidget {
  final Map cls;
  final List<dynamic> teachersList;
  final List<String> availableSubjects;
  final ValueChanged<String> onAddCustomSubject;
  final Future<void> Function() onSaved;

  const _ClassAssignmentsSheet({
    required this.cls,
    required this.teachersList,
    required this.availableSubjects,
    required this.onAddCustomSubject,
    required this.onSaved,
  });

  @override
  State<_ClassAssignmentsSheet> createState() => _ClassAssignmentsSheetState();
}

class _ClassAssignmentsSheetState extends State<_ClassAssignmentsSheet> {
  late final List<String> _selectedSubjects;
  late final Map<String, String> _subjectTeachers;
  String? _classTeacherId;
  final List<String> _localCustomSubjects = [];
  final _customSubjectCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedSubjects = [];
    _subjectTeachers = {};
    final ct = widget.cls['class_teacher_id']?.toString().trim() ?? '';
    _classTeacherId = ct.isNotEmpty ? ct : null;
    final classKey = '${widget.cls['grade']}-${widget.cls['section']}';
    final existing = (widget.cls['assignments'] as List?) ?? [];
    for (final a in existing) {
      final sub = a['subject']?.toString().trim() ?? '';
      if (sub.isEmpty) continue;
      if (!_selectedSubjects.contains(sub)) _selectedSubjects.add(sub);
      final tid = a['teacher_id']?.toString().trim() ?? '';
      if (tid.isNotEmpty) _subjectTeachers[sub] = tid;
    }
    for (final t in widget.teachersList) {
      final tClasses = (t['assigned_classes'] as List?)?.map((e) => e.toString()).toList() ?? [];
      if (!tClasses.contains(classKey)) continue;
      final tid = t['id']?.toString().trim() ?? '';
      if (tid.isEmpty) continue;
      final tSubs = (t['subjects'] as List?)?.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList() ?? [];
      for (final s in tSubs) {
        if (!_selectedSubjects.contains(s)) _selectedSubjects.add(s);
        _subjectTeachers.putIfAbsent(s, () => tid);
      }
    }
  }

  @override
  void dispose() {
    _customSubjectCtrl.dispose();
    super.dispose();
  }

  List<String> get _allSubjects {
    final set = <String>{...widget.availableSubjects, ..._localCustomSubjects, ..._selectedSubjects};
    return set.toList()..sort();
  }

  void _toggleSubject(String sub) {
    setState(() {
      if (_selectedSubjects.contains(sub)) {
        _selectedSubjects.remove(sub);
        _subjectTeachers.remove(sub);
      } else {
        _selectedSubjects.add(sub);
      }
    });
  }

  void _addCustomSubject() {
    final trimmed = _customSubjectCtrl.text.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_allSubjects.contains(trimmed)) {
        _localCustomSubjects.add(trimmed);
        widget.onAddCustomSubject(trimmed);
      }
      if (!_selectedSubjects.contains(trimmed)) {
        _selectedSubjects.add(trimmed);
      }
      _customSubjectCtrl.clear();
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final payload = {
        'class_teacher_id': (_classTeacherId?.isNotEmpty ?? false) ? _classTeacherId : null,
        'assignments': _selectedSubjects.map((sub) => {
          'subject': sub,
          'teacher_id': (_subjectTeachers[sub]?.isNotEmpty ?? false) ? _subjectTeachers[sub] : null,
        }).toList(),
      };
      final res = await api.put('/classes/${widget.cls['id']}/assignments', payload);
      if (!mounted) return;
      if (res.statusCode == 200) {
        Navigator.pop(context);
        await widget.onSaved();
      } else {
        final body = jsonDecode(res.body);
        setState(() {
          _error = body['detail']?.toString() ?? l10n.adminUsersAssignmentsFailed;
          _saving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = l10n.adminUsersAssignmentsFailed;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final classKey = '${widget.cls['grade']}-${widget.cls['section']}';
    final studentCount = (widget.cls['student_count'] as int?) ?? 0;

    return Container(
      decoration: const BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppConstants.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.adminUsersAssignSubjectsTeachers,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                    ),
                    Text(
                      l10n.adminUsersAssignSubjectsSubtitle(classKey, studentCount),
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, color: AppConstants.onSurfaceVariant)),
                    ),
                  ],
                ),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
          const Divider(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CLASS TEACHER (1 PER CLASS, CAN TAKE ATTENDANCE)',
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: widget.teachersList.any((t) => t['id'].toString() == _classTeacherId) ? (_classTeacherId ?? '') : '',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('No Class Teacher (Optional)', style: TextStyle(fontSize: 12))),
                      ...widget.teachersList.where((t) {
                        final tid = t['id'].toString();
                        if (tid == _classTeacherId) return true;
                        final tSubs = (t['subjects'] as List?)?.map((e) => e.toString()).toList() ?? [];
                        final tClasses = (t['assigned_classes'] as List?)?.map((e) => e.toString()).toList() ?? [];
                        final isGeneral = tSubs.contains('General');
                        return isGeneral || tClasses.isEmpty || tClasses.contains(classKey);
                      }).map((t) {
                        final name = (t['full_name'] ?? '${t['first_name'] ?? ''} ${t['last_name'] ?? ''}').toString().trim();
                        return DropdownMenuItem(
                          value: t['id'].toString(),
                          child: Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _classTeacherId = (val == null || val.isEmpty) ? null : val;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.adminUsersSelectSubjects,
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _allSubjects.map((sub) {
                      final active = _selectedSubjects.contains(sub);
                      return GestureDetector(
                        onTap: () => _toggleSubject(sub),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? AppConstants.primary : AppConstants.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: active ? AppConstants.primary : AppConstants.outlineVariant.withOpacity(0.4)),
                          ),
                          child: Text(
                            sub,
                            style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: active ? Colors.white : AppConstants.onSurface)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customSubjectCtrl,
                          onSubmitted: (_) => _addCustomSubject(),
                          decoration: InputDecoration(
                            hintText: l10n.adminUsersAddCustomSubjectHint,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _addCustomSubject,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppConstants.primary.withValues(alpha: 0.12),
                          foregroundColor: AppConstants.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(l10n.adminUsersAdd, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  if (_selectedSubjects.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.adminUsersAssignTeachersToSubjects,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                    ),
                    const SizedBox(height: 8),
                    ..._selectedSubjects.map((sub) {
                      final currentTid = _subjectTeachers[sub];
                      final eligibleTeachers = widget.teachersList.where((t) {
                        final tid = t['id'].toString();
                        if (tid == currentTid) return true;
                        final tSubs = (t['subjects'] as List?)?.map((e) => e.toString()).toList() ?? [];
                        final tClasses = (t['assigned_classes'] as List?)?.map((e) => e.toString()).toList() ?? [];
                        final isGeneral = tSubs.contains('General');
                        if (isGeneral) return true;
                        final matchesSubject = tSubs.contains(sub);
                        final matchesClass = tClasses.isEmpty || tClasses.contains(classKey);
                        return matchesSubject && matchesClass;
                      }).toList();
                      final validTid = eligibleTeachers.any((t) => t['id'].toString() == currentTid) ? currentTid : null;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sub, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: validTid ?? '',
                              isExpanded: true,
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              items: [
                                DropdownMenuItem(value: '', child: Text(l10n.adminUsersNoTeacherOptional, style: const TextStyle(fontSize: 12))),
                                ...eligibleTeachers.map((t) {
                                  final name = (t['full_name'] ?? '${t['first_name'] ?? ''} ${t['last_name'] ?? ''}').toString().trim();
                                  final tSubs = (t['subjects'] as List?)?.map((e) => e.toString()).toList() ?? [];
                                  final teachesThis = tSubs.contains(sub);
                                  return DropdownMenuItem(
                                    value: t['id'].toString(),
                                    child: Text(teachesThis ? '$name ★' : name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  if (val == null || val.isEmpty) {
                                    _subjectTeachers.remove(sub);
                                  } else {
                                    _subjectTeachers[sub] = val;
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: AppConstants.error, fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(l10n.adminUsersSaveAssignments, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
