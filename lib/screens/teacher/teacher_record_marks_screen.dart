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

class TeacherRecordMarksScreen extends StatefulWidget {
  const TeacherRecordMarksScreen({Key? key}) : super(key: key);

  @override
  State<TeacherRecordMarksScreen> createState() => _TeacherRecordMarksScreenState();
}

class _TeacherRecordMarksScreenState extends State<TeacherRecordMarksScreen> {
  List<String> _assignedClasses = [];
  List<String> _subjects = [];
  late String _selectedClass;
  late String _selectedSubject;

  final _testTitleController = TextEditingController();
  final _totalMarksController = TextEditingController(text: '100');
  DateTime _testDate = DateTime.now();

  List<dynamic> _students = [];
  final Map<String, TextEditingController> _marksControllers = {};
  bool _isLoading = false;
  bool _isPublishing = false;
  String? _message;
  bool _messageIsSuccess = false;

  List<dynamic> _recentResults = [];

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.assignedClasses != null && user!.assignedClasses!.isNotEmpty) _assignedClasses = user.assignedClasses!;
    if (user?.subjects != null && user!.subjects!.isNotEmpty) _subjects = user.subjects!;
    _selectedClass = _assignedClasses.isNotEmpty ? _assignedClasses.first : '';
    _selectedSubject = _subjects.isNotEmpty ? _subjects.first : '';
    if (_selectedClass.isNotEmpty && _selectedSubject.isNotEmpty) _loadRoster();
  }

  @override
  void dispose() {
    _testTitleController.dispose();
    _totalMarksController.dispose();
    for (final c in _marksControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadRoster() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    final parts = _selectedClass.split('-');
    try {
      final res = await apiService.get('/students', params: {'grade': parts[0], 'section': parts.length > 1 ? parts[1] : ''});
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        // A class doesn't mean every student in it takes every subject —
        // only show/record for students actually enrolled in the subject
        // currently selected (mirrors the same filter on the website).
        final eligible = data.where((s) => (s['subjects'] as List?)?.contains(_selectedSubject) ?? false).toList();
        setState(() {
          _students = eligible;
          for (final c in _marksControllers.values) {
            c.dispose();
          }
          _marksControllers.clear();
          for (final s in eligible) {
            _marksControllers[s['user_id'].toString()] = TextEditingController();
          }
        });
      }

      final resultsRes = await apiService.get('/results', params: {'grade': parts[0], 'section': parts.length > 1 ? parts[1] : '', 'subject': _selectedSubject});
      if (resultsRes.statusCode == 200) {
        setState(() => _recentResults = jsonDecode(resultsRes.body));
      }
    } catch (e) {
      print('Failed to load roster: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  double get _totalMarks => double.tryParse(_totalMarksController.text) ?? 100;

  int get _completionCount => _marksControllers.values.where((c) => c.text.trim().isNotEmpty).length;

  double get _classAverage {
    final scores = _marksControllers.values.where((c) => c.text.trim().isNotEmpty).map((c) => (double.tryParse(c.text) ?? 0) / _totalMarks * 100).toList();
    if (scores.isEmpty) return 0;
    return scores.reduce((a, b) => a + b) / scores.length;
  }

  // Distinct test titles already recorded for this class/subject, with each test's class average.
  List<Map<String, dynamic>> get _recentTestSummaries {
    final Map<String, List<double>> grouped = {};
    for (final r in _recentResults) {
      final title = r['test_title']?.toString() ?? '';
      grouped.putIfAbsent(title, () => []).add((r['percentage'] as num?)?.toDouble() ?? 0);
    }
    return grouped.entries.map((e) => {'title': e.key, 'avg': e.value.reduce((a, b) => a + b) / e.value.length, 'count': e.value.length}).toList();
  }

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    if (_testTitleController.text.trim().isEmpty) {
      setState(() { _messageIsSuccess = false; _message = l10n.teacherMarksTestTitleRequired; });
      return;
    }
    if (_completionCount == 0) {
      setState(() { _messageIsSuccess = false; _message = l10n.teacherMarksMarksRequired; });
      return;
    }
    setState(() {
      _isPublishing = true;
      _message = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final parts = _selectedClass.split('-');
    final testDateStr = '${_testDate.year}-${_testDate.month.toString().padLeft(2, '0')}-${_testDate.day.toString().padLeft(2, '0')}';

    final payload = <Map<String, dynamic>>[];
    for (final s in _students) {
      final uid = s['user_id'].toString();
      final marksText = _marksControllers[uid]?.text.trim() ?? '';
      if (marksText.isEmpty) continue;
      payload.add({
        'student_id': uid,
        'subject': _selectedSubject,
        'test_title': _testTitleController.text.trim(),
        'test_type': 'Unit',
        'grade': parts[0],
        'section': parts.length > 1 ? parts[1] : '',
        'marks_obtained': double.tryParse(marksText) ?? 0,
        'total_marks': _totalMarks,
        'test_date': testDateStr,
        'remarks': '',
      });
    }

    try {
      final res = await apiService.postList('/results/bulk', payload);
      if (res.statusCode != 200 && res.statusCode != 201) {
        throw Exception('Status ${res.statusCode}');
      }
      setState(() { _messageIsSuccess = true; _message = l10n.teacherMarksRecordedSuccess(payload.length); });
      _testTitleController.clear();
      for (final c in _marksControllers.values) {
        c.clear();
      }
      _loadRoster();
    } catch (e) {
      print('Failed to submit marks: $e');
      if (mounted) setState(() { _messageIsSuccess = false; _message = AppLocalizations.of(context).teacherMarksRecordFailed; });
    }
    if (mounted) setState(() => _isPublishing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.teacherMarksTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRoster,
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

              Container(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _dropdown(l10n, l10n.teacherHomeworkClassLabel, _selectedClass, _assignedClasses, (v) {
                          setState(() => _selectedClass = v!);
                          _loadRoster();
                        })),
                        const SizedBox(width: 8),
                        Expanded(child: _dropdown(l10n, l10n.teacherStudyMaterialSubjectLabel, _selectedSubject, _subjects, (v) {
                          setState(() => _selectedSubject = v!);
                          _loadRoster();
                        })),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    _textField(l10n.teacherMarksTestTitleLabel, _testTitleController, hint: l10n.teacherMarksTestTitleHint, required: true),
                    const SizedBox(height: AppConstants.spaceSm),
                    Row(
                      children: [
                        Expanded(child: _textField(l10n.teacherMarksTotalMarksLabel, _totalMarksController, keyboardType: TextInputType.number)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              final picked = await showDatePicker(context: context, initialDate: _testDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                              if (picked != null) setState(() => _testDate = picked);
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(labelText: l10n.teacherMarksTestDateLabel, labelStyle: const TextStyle(fontSize: 11), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
                              child: Text('${_testDate.year}-${_testDate.month.toString().padLeft(2, '0')}-${_testDate.day.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),

              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.5,
                children: [
                  _statTile(l10n.teacherMarksClassAvg, '${_classAverage.toStringAsFixed(0)}%', AppConstants.primary),
                  _statTile(l10n.teacherMarksCompleted, '$_completionCount/${_students.length}', AppConstants.emerald),
                  _statTile(l10n.teacherMarksTotalMarksLabel, '${_totalMarks.toStringAsFixed(0)}', AppConstants.amber),
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),

              Text(l10n.teacherMarksClassRosterHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
              const SizedBox(height: AppConstants.spaceSm),
              if (_isLoading)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
              else if (_students.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                  child: Center(child: Text(l10n.teacherMarksNoStudentsEnrolled(_selectedClass, _selectedSubject), style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                )
              else
                ..._students.map((s) {
                  final uid = s['user_id'].toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                    child: Row(
                      children: [
                        SizedBox(width: 28, child: Text(s['roll_number']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant)))),
                        Expanded(
                          child: Text(s['full_name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _marksControllers[uid],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              hintText: '/ ${_totalMarks.toStringAsFixed(0)}',
                              hintStyle: const TextStyle(fontSize: 10),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: AppConstants.spaceLg),

              ElevatedButton.icon(
                onPressed: _isPublishing ? null : _publish,
                icon: const Icon(Icons.publish, size: 16),
                label: Text(_isPublishing ? l10n.teacherMarksPublishing : l10n.teacherMarksPublishResults, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              if (_recentTestSummaries.isNotEmpty) ...[
                Text(l10n.teacherMarksRecentTestsHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                const SizedBox(height: AppConstants.spaceSm),
                ..._recentTestSummaries.map((t) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t['title'].toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                Text(l10n.teacherMarksSubmissionsCount(t['count'] as int), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                              ],
                            ),
                          ),
                          Text(l10n.teacherMarksAvgSuffix((t['avg'] as double).toStringAsFixed(0)), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                        ],
                      ),
                    )),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dropdown(AppLocalizations l10n, String label, String value, List<String> options, ValueChanged<String?> onChanged) {
    // Guard against the current value not being in the options list (e.g. a
    // teacher with no assigned classes/subjects yet), which would otherwise
    // crash the DropdownButton.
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

  Widget _textField(String label, TextEditingController controller, {String? hint, TextInputType? keyboardType, bool required = false}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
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

  Widget _statTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
          const SizedBox(height: 3),
          Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color))),
        ],
      ),
    );
  }
}
