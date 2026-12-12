import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/report_utils.dart';
import '../../utils/export_utils.dart';
import '../../widgets/report_widgets.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

// Mobile port of AcademicsHub.jsx's TEACHER "reports" tab: a config
// dashboard (Class Reports / Individual Reports cards + filter bar) and a
// detailed class-report results view (reportsViewMode: 'config' | 'class_report'
// on the website). Individual student reports open in a modal bottom sheet.
//
// Class and subject options are read straight from the teacher's own auth
// profile (assigned_classes / subjects) rather than fetched from /classes —
// a teacher can only ever generate reports for their own assignments. The
// backend enforces the same restriction on /attendance and /results, so this
// is a UI convenience on top of a real server-side guarantee, not the only
// line of defense.
class TeacherReportsScreen extends StatefulWidget {
  const TeacherReportsScreen({Key? key}) : super(key: key);

  @override
  State<TeacherReportsScreen> createState() => _TeacherReportsScreenState();
}

class _TeacherReportsScreenState extends State<TeacherReportsScreen> {
  String _viewMode = 'config'; // config | class_report

  String _selectedClass = '';
  String _selectedSubject = '';
  String _classPreset = 'month';
  late DateTime _classStart;
  late DateTime _classEnd;

  List<dynamic> _classStudents = [];
  List<dynamic> _classAttendance = [];
  List<dynamic> _classResults = [];
  bool _classDataLoading = false;

  List<String> get _assignedClasses => Provider.of<AuthProvider>(context, listen: false).user?.assignedClasses ?? [];
  List<String> get _assignedSubjects => Provider.of<AuthProvider>(context, listen: false).user?.subjects ?? [];

  @override
  void initState() {
    super.initState();
    final r = computePresetRange('month');
    _classStart = r.start;
    _classEnd = r.end;
    final classes = _assignedClasses;
    final subjects = _assignedSubjects;
    _selectedClass = classes.isNotEmpty ? classes.first : '';
    _selectedSubject = subjects.isNotEmpty ? subjects.first : '';
    if (_selectedClass.isNotEmpty && _selectedSubject.isNotEmpty) _loadClassData();
  }

  Future<void> _loadClassData() async {
    if (_selectedClass.isEmpty || _selectedSubject.isEmpty) return;
    setState(() => _classDataLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    final parts = _selectedClass.split('-');
    final grade = parts[0];
    final section = parts.length > 1 ? parts[1] : '';
    try {
      final studRes = await apiService.get('/students', params: {'grade': grade, 'section': section});
      final attRes = await apiService.get('/attendance', params: {'grade': grade, 'section': section, 'subject': _selectedSubject});
      final resRes = await apiService.get('/results', params: {'grade': grade, 'section': section, 'subject': _selectedSubject});
      setState(() {
        _classStudents = studRes.statusCode == 200 ? jsonDecode(studRes.body) : [];
        _classAttendance = attRes.statusCode == 200 ? jsonDecode(attRes.body) : [];
        _classResults = resRes.statusCode == 200 ? jsonDecode(resRes.body) : [];
      });
    } catch (e) {
      print('Failed to load class report data: $e');
    }
    if (mounted) setState(() => _classDataLoading = false);
  }

  void _selectClass(String cls) {
    if (cls == _selectedClass) return;
    setState(() => _selectedClass = cls);
    _loadClassData();
  }

  void _selectSubject(String subj) {
    if (subj == _selectedSubject) return;
    setState(() => _selectedSubject = subj);
    _loadClassData();
  }

  void _applyClassPreset(String preset) {
    setState(() {
      _classPreset = preset;
      if (preset != 'custom') {
        final r = computePresetRange(preset);
        _classStart = r.start;
        _classEnd = r.end;
      }
    });
  }

  void _openIndividualModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IndividualReportSheet(
        availableStandards: _assignedClasses,
        availableSubjects: _assignedSubjects,
        initialStandard: _selectedClass,
        initialSubject: _selectedSubject,
      ),
    );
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
        leading: _viewMode == 'class_report'
            ? IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => setState(() => _viewMode = 'config'))
            : null,
        title: Text(l10n.reportsPerformanceReportsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: (_assignedClasses.isEmpty || _assignedSubjects.isEmpty)
          ? _noAssignmentsState(l10n)
          : _viewMode == 'config'
              ? _buildConfigView(l10n)
              : _buildClassReportView(l10n),
    );
  }

  Widget _noAssignmentsState(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school_outlined, size: 48, color: AppConstants.outlineVariant),
            const SizedBox(height: 10),
            Text(l10n.teacherReportsNoAssignments, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Shared horizontal-scroll class/subject chip row
  // ---------------------------------------------------------------------

  Widget _chipRow(AppLocalizations l10n, List<String> options, String selected, ValueChanged<String> onSelect, {bool classLabel = false}) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: options.map((o) {
          final isSelected = selected == o;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(o),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppConstants.primary : AppConstants.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(18),
                  border: isSelected ? null : Border.all(color: AppConstants.outlineVariant.withOpacity(0.5)),
                ),
                child: Text(
                  classLabel ? l10n.studyMaterialClassLabel(o) : o,
                  style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppConstants.onSurfaceVariant)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Config dashboard
  // ---------------------------------------------------------------------

  TestResultsSummary get _testSummary {
    final eligible = _classStudents.where((s) => (s['subjects'] as List?)?.contains(_selectedSubject) ?? false).toList();
    return computeTestResultsSummary(_classResults, eligible);
  }

  Widget _buildConfigView(AppLocalizations l10n) {
    return RefreshIndicator(
      onRefresh: _loadClassData,
      color: AppConstants.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.filter_list_rounded, size: 18, color: AppConstants.onSurface),
                      const SizedBox(width: 6),
                      Text(l10n.teacherReportsClassSubjectHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  Text(l10n.teacherReportsYourClasses, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
                  const SizedBox(height: 6),
                  _chipRow(l10n, _assignedClasses, _selectedClass, _selectClass, classLabel: true),
                  const SizedBox(height: AppConstants.spaceMd),
                  Text(l10n.teacherReportsYourSubjects, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
                  const SizedBox(height: 6),
                  _chipRow(l10n, _assignedSubjects, _selectedSubject, _selectSubject),
                  const SizedBox(height: AppConstants.spaceMd),
                  ReportPeriodFilter(
                    presets: kModalDatePresets,
                    selectedPreset: _classPreset,
                    onPresetChanged: _applyClassPreset,
                    startDate: _classStart,
                    endDate: _classEnd,
                    onStartChanged: (d) => setState(() => _classStart = d),
                    onEndChanged: (d) => setState(() => _classEnd = d),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),
                  Divider(height: 1, color: AppConstants.outlineVariant.withOpacity(0.35)),
                  const SizedBox(height: AppConstants.spaceLg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 42, height: 42, decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.groups_rounded, color: AppConstants.primary, size: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.teacherReportsClassReports, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                            const SizedBox(height: 2),
                            Text(l10n.teacherReportsClassSubjectLine(_selectedClass, _selectedSubject), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  ElevatedButton.icon(
                    onPressed: _classDataLoading ? null : () => setState(() => _viewMode = 'class_report'),
                    icon: const Icon(Icons.trending_up_rounded, size: 16),
                    label: Text(l10n.teacherReportsDetailedClassReport, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            _choiceCard(
              icon: Icons.person_rounded,
              iconColor: AppConstants.emerald,
              title: l10n.teacherReportsIndividualReports,
              subtitle: l10n.teacherReportsIndividualReportsDesc,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.teacherReportsFeaturesHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.4))),
                      const SizedBox(height: 6),
                      ..._features(l10n).map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('•  ', style: TextStyle(fontSize: 11, color: AppConstants.onSurfaceVariant)),
                                Expanded(child: Text(f, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)))),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _openIndividualModal,
                  icon: const Icon(Icons.person_search_rounded, size: 16),
                  label: Text(l10n.teacherReportsStudentReportButton, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  List<String> _features(AppLocalizations l10n) => [
    l10n.teacherReportsFeature1,
    l10n.teacherReportsFeature2,
    l10n.teacherReportsFeature3,
    l10n.teacherReportsFeature4,
    l10n.teacherReportsFeature5,
  ];

  Widget _choiceCard({required IconData icon, required Color iconColor, required String title, required String subtitle, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: iconColor, size: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                    const SizedBox(height: 2),
                    Text(subtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          ...children,
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color))),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color))),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Detailed class report view
  // ---------------------------------------------------------------------

  ClassReport get _classReport => computeClassReport(_classStudents, _classAttendance, _classStart, _classEnd, _selectedClass);

  Future<void> _exportPdf() async {
    final l10n = AppLocalizations.of(context);
    final r = _classReport;
    final testSummary = _testSummary;
    await exportReportPdf(
      context: context,
      title: l10n.teacherReportsClassReportTitle(_selectedClass, _selectedSubject),
      subtitle: '${dmyDate(_classStart)} to ${dmyDate(_classEnd)}',
      summary: {
        l10n.teacherDashTotalStudents: '${r.totalStudents}',
        l10n.teacherReportsSchoolDays: '${r.schoolDays}',
        l10n.reportsAttendanceRate: '${r.overallRate}%',
        l10n.teacherReportsTestsRecorded: '${testSummary.totalTests}',
        l10n.teacherReportsTestAverage: '${testSummary.classAverage}%',
      },
      tables: [
        PdfTableSection(
          heading: l10n.teacherReportsAttendanceHeading,
          columns: [l10n.teacherReportsColStudent, l10n.reportsColPresent, l10n.reportsColAbsent, l10n.reportsColRate],
          rows: r.students.map((s) => [s.name, '${s.present}', '${s.absent}', '${s.markedRate}%']).toList(),
        ),
        PdfTableSection(
          heading: l10n.teacherReportsTestResultsHeading,
          columns: [l10n.teacherReportsColStudent, l10n.teacherReportsColTestsTaken, l10n.teacherReportsColAverageScore],
          rows: testSummary.students.map((s) => [s.name, '${s.testCount}', '${s.averagePercentage}%']).toList(),
        ),
      ],
      filename: 'class_report_${_selectedClass}_$_selectedSubject.pdf',
    );
  }

  Future<void> _exportCsv() async {
    final l10n = AppLocalizations.of(context);
    final r = _classReport;
    final content = buildClassReportCsv(r, _classStart, _classEnd, l10n.studyMaterialClassLabel(_selectedClass), testResults: _testSummary, subjectLabel: _selectedSubject);
    await exportReportCsv(context, filename: 'class_report_${_selectedClass}_$_selectedSubject.csv', csvContent: content);
  }

  Widget _buildClassReportView(AppLocalizations l10n) {
    if (_classDataLoading) {
      return const Center(child: CircularProgressIndicator(color: AppConstants.primary));
    }
    final report = _classReport;
    final testSummary = _testSummary;
    return RefreshIndicator(
      onRefresh: _loadClassData,
      color: AppConstants.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.teacherReportsYourClasses, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
            const SizedBox(height: 6),
            _chipRow(l10n, _assignedClasses, _selectedClass, _selectClass, classLabel: true),
            const SizedBox(height: 10),
            Text(l10n.teacherReportsYourSubjects, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
            const SizedBox(height: 6),
            _chipRow(l10n, _assignedSubjects, _selectedSubject, _selectSubject),
            const SizedBox(height: AppConstants.spaceMd),
            Text(l10n.teacherReportsClassSubjectLine(_selectedClass, _selectedSubject), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
            Text('${dmyDate(_classStart)} to ${dmyDate(_classEnd)}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppConstants.outline))),
            const SizedBox(height: AppConstants.spaceMd),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                    label: Text(l10n.reportsExportPdf, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportCsv,
                    icon: const Icon(Icons.table_view_rounded, size: 15),
                    label: Text(l10n.reportsExportCsv, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                    style: OutlinedButton.styleFrom(foregroundColor: AppConstants.primary, side: const BorderSide(color: AppConstants.primary), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceLg),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                ReportStatCard(label: l10n.teacherDashTotalStudents, value: '${report.totalStudents}', icon: Icons.groups_rounded, color: AppConstants.primary),
                ReportStatCard(label: l10n.teacherReportsSchoolDays, value: '${report.schoolDays}', icon: Icons.calendar_today_rounded, color: AppConstants.primary),
                ReportStatCard(label: l10n.reportsAttendanceRate, value: '${report.overallRate}%', icon: Icons.trending_up_rounded, color: report.overallRate < 75 ? AppConstants.error : AppConstants.primary),
                ReportStatCard(label: l10n.reportsPresentDays, value: '${report.totalPresent}', icon: Icons.check_circle_rounded, color: AppConstants.emerald),
              ],
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherReportsAttendanceDistribution, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _distributionTile(l10n.teacherReportsExcellent, '≥90%', report.distribution['excellent'] ?? 0, report.totalStudents, AppConstants.emerald)),
                const SizedBox(width: 8),
                Expanded(child: _distributionTile(l10n.teacherReportsGood, '75-89%', report.distribution['good'] ?? 0, report.totalStudents, AppConstants.amber)),
                const SizedBox(width: 8),
                Expanded(child: _distributionTile(l10n.teacherReportsAttention, '<75%', report.distribution['attention'] ?? 0, report.totalStudents, AppConstants.error)),
              ],
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherReportsTestResultsSubject(_selectedSubject), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 10),
            if (testSummary.totalEntries == 0)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                child: Center(child: Text(l10n.teacherReportsNoTestResultsClass, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
              )
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  ReportStatCard(label: l10n.teacherReportsTestsRecorded, value: '${testSummary.totalTests}', icon: Icons.quiz_rounded, color: AppConstants.primary),
                  ReportStatCard(label: l10n.teacherReportsClassAverage, value: '${testSummary.classAverage}%', icon: Icons.grade_rounded, color: testSummary.classAverage < 50 ? AppConstants.error : AppConstants.emerald),
                ],
              ),
              const SizedBox(height: 10),
              ...testSummary.students.where((s) => s.testCount > 0).map((s) => _testResultRow(l10n, s)),
            ],
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherReportsAttendancePerformance(_selectedClass), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 10),
            if (report.students.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                child: Center(child: Text(l10n.teacherReportsNoStudentsForClass, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
              )
            else
              ...report.students.map((s) => _performanceRow(l10n, s)),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherReportsCalendarHeading, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 4),
            Text(l10n.teacherReportsCalendarHint, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            const SizedBox(height: 10),
            _buildClassCalendarGrid(l10n, report),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildClassCalendarGrid(AppLocalizations l10n, ClassReport report) {
    final dates = <DateTime>[];
    DateTime cur = DateTime(_classStart.year, _classStart.month, _classStart.day);
    final end = DateTime(_classEnd.year, _classEnd.month, _classEnd.day);

    while (!cur.isAfter(end)) {
      dates.add(cur);
      cur = cur.add(const Duration(days: 1));
    }

    final locale = Localizations.localeOf(context).languageCode;
    // Sunday(1)..Saturday(7) — DateTime(2000,1,2) is a Sunday, used as an anchor to derive locale weekday abbreviations in Sun-first order.
    final weekdayLabels = List.generate(7, (i) => DateFormat.E(locale).format(DateTime(2000, 1, 2 + i)));
    final firstWeekday = dates.isNotEmpty ? dates.first.weekday % 7 : 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: weekdayLabels
                .map((w) => Expanded(
                      child: Center(
                        child: Text(w, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant))),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dates.length + firstWeekday,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (context, i) {
              if (i < firstWeekday) return const SizedBox.shrink();
              final date = dates[i - firstWeekday];
              final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

              final dayRecs = _classAttendance.where((r) => r['date']?.toString().split('T').first == dateStr).toList();

              Color bg = AppConstants.outlineVariant.withOpacity(0.3);
              Color fg = AppConstants.onSurfaceVariant;

              if (dayRecs.isNotEmpty) {
                final presentCount = dayRecs.where((r) {
                  final st = r['status']?.toString().toLowerCase() ?? '';
                  return st == 'present' || st == 'late';
                }).length;
                final pct = (presentCount / dayRecs.length) * 100;

                if (pct >= 85) {
                  bg = AppConstants.emerald;
                  fg = Colors.white;
                } else if (pct >= 60) {
                  bg = AppConstants.amber;
                  fg = Colors.white;
                } else {
                  bg = AppConstants.error;
                  fg = Colors.white;
                }
              }

              return InkWell(
                onTap: () => _showDateAttendanceModal(l10n, date),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                  child: Text('${date.day}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              _legendDot(AppConstants.emerald, l10n.teacherReportsHighLegend),
              _legendDot(AppConstants.amber, l10n.teacherReportsModerateLegend),
              _legendDot(AppConstants.error, l10n.teacherReportsLowLegend),
              _legendDot(AppConstants.outlineVariant, l10n.teacherReportsNoRecordLegend),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
      ],
    );
  }

  List<dynamic> get _eligibleStudents {
    if (_selectedSubject.isEmpty) return _classStudents;
    return _classStudents.where((s) {
      final subjs = s['subjects'] as List?;
      if (subjs != null && subjs.isNotEmpty) {
        return subjs.contains(_selectedSubject);
      }
      return true;
    }).toList();
  }

  void _showDateAttendanceModal(AppLocalizations l10n, DateTime date) {
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final dayRecs = _classAttendance.where((r) => r['date']?.toString().split('T').first == dateStr).toList();

    int presentCount = 0;
    int absentCount = 0;
    int leaveCount = 0;
    int noRecordCount = 0;

    final studentStatusList = _eligibleStudents.map<Map<String, String>>((s) {
      final userId = s['user_id']?.toString() ?? s['id']?.toString() ?? '';
      final sName = s['full_name']?.toString() ?? s['name']?.toString() ?? l10n.studentDashStudentFallback;
      final roll = s['roll_number']?.toString() ?? '';

      dynamic rec;
      for (final r in dayRecs) {
        final rId = r['student_id']?.toString() ?? r['student_user_id']?.toString() ?? '';
        if (rId == userId) {
          rec = r;
          break;
        }
      }

      String status = 'no_record';
      if (rec != null) {
        final st = rec['status']?.toString().toLowerCase() ?? '';
        if (st == 'present' || st == 'late') {
          status = 'present';
          presentCount++;
        } else if (st == 'absent') {
          status = 'absent';
          absentCount++;
        } else if (st == 'leave' || st == 'on_leave' || st == 'on leave') {
          status = 'leave';
          leaveCount++;
        } else {
          status = st;
        }
      } else {
        noRecordCount++;
      }

      return {
        'name': sName,
        'roll': roll,
        'status': status,
      };
    }).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.75,
        decoration: const BoxDecoration(
          color: AppConstants.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 20, color: AppConstants.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.teacherReportsAttendanceDateTitle(dmyDate(date)), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                      Text(l10n.teacherReportsClassSubjectLine(_selectedClass, _selectedSubject), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _miniStat(l10n.teacherReportsPresentWord, '$presentCount', AppConstants.emerald)),
                const SizedBox(width: 6),
                Expanded(child: _miniStat(l10n.teacherReportsAbsentWord, '$absentCount', AppConstants.error)),
                const SizedBox(width: 6),
                Expanded(child: _miniStat(l10n.teacherReportsOnLeaveWord, '$leaveCount', AppConstants.amber)),
                const SizedBox(width: 6),
                Expanded(child: _miniStat(l10n.teacherReportsNoRecordWord, '$noRecordCount', AppConstants.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.teacherReportsStudentRosterHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.4))),
            const SizedBox(height: 8),
            Expanded(
              child: studentStatusList.isEmpty
                  ? Center(child: Text(l10n.teacherReportsNoStudentsInClass, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant))))
                  : ListView.builder(
                      itemCount: studentStatusList.length,
                      itemBuilder: (ctx, idx) {
                        final item = studentStatusList[idx];
                        Color badgeBg;
                        Color badgeFg;
                        String statusText;

                        switch (item['status']) {
                          case 'present':
                            badgeBg = AppConstants.emerald.withOpacity(0.12);
                            badgeFg = AppConstants.emerald;
                            statusText = l10n.teacherReportsPresentWord;
                            break;
                          case 'absent':
                            badgeBg = AppConstants.error.withOpacity(0.12);
                            badgeFg = AppConstants.error;
                            statusText = l10n.teacherReportsAbsentWord;
                            break;
                          case 'leave':
                            badgeBg = AppConstants.amber.withOpacity(0.12);
                            badgeFg = AppConstants.amber;
                            statusText = l10n.teacherReportsOnLeaveWord;
                            break;
                          default:
                            badgeBg = AppConstants.outlineVariant.withOpacity(0.2);
                            badgeFg = AppConstants.onSurfaceVariant;
                            statusText = l10n.teacherReportsNoRecordWord;
                            break;
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25)),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: badgeFg.withOpacity(0.15),
                                child: Text(
                                  item['name']!.isNotEmpty ? item['name']![0].toUpperCase() : 'S',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeFg),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item['name']!, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                    if (item['roll']!.isNotEmpty)
                                      Text(l10n.resultsRollLabel(item['roll']!), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, color: AppConstants.onSurfaceVariant))),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                                child: Text(statusText, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: badgeFg))),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _testResultRow(AppLocalizations l10n, StudentTestRow s) {
    Color color = AppConstants.emerald;
    if (s.averagePercentage < 40) {
      color = AppConstants.error;
    } else if (s.averagePercentage < 60) {
      color = AppConstants.amber;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
      child: Row(
        children: [
          CircleAvatar(radius: 16, backgroundColor: AppConstants.amber.withOpacity(0.12), child: Text(s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S', style: const TextStyle(color: AppConstants.amber, fontWeight: FontWeight.bold, fontSize: 12))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(l10n.teacherReportsTestsCountSuffix(s.testCount), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
          Text('${s.averagePercentage}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: color))),
        ],
      ),
    );
  }

  Widget _distributionTile(String label, String range, int count, int total, Color color) {
    final pct = total > 0 ? roundToOneDecimal(count / total * 100) : 0.0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: color.withOpacity(0.25))),
      child: Column(
        children: [
          Text('$count', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color))),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color))),
          Text(range, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: color.withOpacity(0.8)))),
          Text('$pct% of students', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: color.withOpacity(0.8)))),
        ],
      ),
    );
  }

  Widget _performanceRow(AppLocalizations l10n, StudentReportRow s) {
    Color color = AppConstants.emerald;
    if (s.markedRate < 75) {
      color = AppConstants.error;
    } else if (s.markedRate < 90) {
      color = AppConstants.amber;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
      child: Row(
        children: [
          CircleAvatar(radius: 16, backgroundColor: AppConstants.primary.withOpacity(0.1), child: Text(s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S', style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 12))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(l10n.teacherReportsDaysPresentSuffix(s.present, s.present + s.absent), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: (s.markedRate / 100).clamp(0.0, 1.0), minHeight: 6, backgroundColor: AppConstants.outlineVariant, color: color),
            ),
          ),
          const SizedBox(width: 8),
          Text('${s.markedRate}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: color))),
        ],
      ),
    );
  }

  Widget _studentAnalysisCard(AppLocalizations l10n, StudentReportRow s, int schoolDays) {
    final attention = s.markedRate < 75;
    final cells = buildCalendarCells(s.dateStatusMap, _classStart, _classEnd).where((c) => !c.isPadding).toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                    Row(children: [
                      const Icon(Icons.phone, size: 11, color: AppConstants.onSurfaceVariant),
                      const SizedBox(width: 3),
                      Text(s.phone, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                    ]),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${s.overallRate}%', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: attention ? AppConstants.error : AppConstants.primary))),
                  Text('${s.present}/$schoolDays days', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppConstants.outline))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: cells.map((c) {
              Color color = AppConstants.outlineVariant;
              if (c.status == 'present') color = AppConstants.emerald;
              if (c.status == 'absent') color = AppConstants.error;
              return Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)));
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _miniStat(l10n.teacherReportsPresentWord, '${s.present}', AppConstants.emerald)),
              const SizedBox(width: 6),
              Expanded(child: _miniStat(l10n.teacherReportsAbsentWord, '${s.absent}', AppConstants.error)),
              const SizedBox(width: 6),
              Expanded(child: _miniStat(l10n.teacherReportsNoRecordWord, '${s.noRecord}', AppConstants.onSurfaceVariant)),
            ],
          ),
          if (attention) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppConstants.errorContainer.withOpacity(0.5), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 15, color: AppConstants.error),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l10n.teacherReportsAttendanceBelow75, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.error)))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Individual Student Report modal — mirrors the website's
// "Individual Student Report" modal overlay in AcademicsHub.jsx.
// ---------------------------------------------------------------------------

class _IndividualReportSheet extends StatefulWidget {
  final List<String> availableStandards;
  final List<String> availableSubjects;
  final String initialStandard;
  final String initialSubject;
  const _IndividualReportSheet({
    required this.availableStandards,
    required this.availableSubjects,
    required this.initialStandard,
    required this.initialSubject,
  });

  @override
  State<_IndividualReportSheet> createState() => _IndividualReportSheetState();
}

class _IndividualReportSheetState extends State<_IndividualReportSheet> {
  late String _standard;
  late String _subject;
  List<dynamic> _students = [];
  String? _selectedStudentId;
  List<dynamic> _attendance = [];
  List<dynamic> _results = [];
  bool _studentsLoading = false;
  bool _attendanceLoading = false;
  bool _resultsLoading = false;

  String _preset = '3months';
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _subject = widget.initialSubject;
    final r = computePresetRange(_preset);
    _start = r.start;
    _end = r.end;
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    if (_standard.isEmpty) return;
    setState(() {
      _studentsLoading = true;
      _selectedStudentId = null;
      _attendance = [];
      _results = [];
    });
    final apiService = Provider.of<ApiService>(context, listen: false);
    final parts = _standard.split('-');
    try {
      final res = await apiService.get('/students', params: {'grade': parts[0], 'section': parts.length > 1 ? parts[1] : ''});
      if (res.statusCode == 200) {
        setState(() => _students = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load students for individual report: $e');
    }
    if (mounted) setState(() => _studentsLoading = false);
  }

  Future<void> _loadStudentAttendance(String userId) async {
    setState(() => _attendanceLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/attendance', params: {'student_id': userId});
      if (res.statusCode == 200) {
        setState(() => _attendance = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load student attendance: $e');
    }
    if (mounted) setState(() => _attendanceLoading = false);
  }

  Future<void> _loadStudentResults(String userId) async {
    if (_subject.isEmpty) return;
    setState(() => _resultsLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/results', params: {'student_id': userId, 'subject': _subject});
      if (res.statusCode == 200) {
        setState(() => _results = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load student results: $e');
    }
    if (mounted) setState(() => _resultsLoading = false);
  }

  void _applyPreset(String preset) {
    setState(() {
      _preset = preset;
      if (preset != 'custom') {
        final r = computePresetRange(preset);
        _start = r.start;
        _end = r.end;
      }
    });
  }

  dynamic get _selectedStudent {
    if (_selectedStudentId == null) return null;
    try {
      return _students.firstWhere((s) => s['user_id']?.toString() == _selectedStudentId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final student = _selectedStudent;
    final stats = student != null ? computeReportStats(_attendance, _start, _end) : null;
    final breakdown = stats != null ? getMonthlyBreakdown(stats.dateStatusMap, _start, _end) : <MonthBreakdown>[];
    final testRows = mapIndividualTestRows(_results);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl))),
          child: Column(
            children: [
              Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.teacherReportsIndividualStudentReport, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppConstants.onSurface))),
                          Text(l10n.teacherReportsIndividualReportSubtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(l10n.teacherReportsStandardLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline))),
                            const SizedBox(height: 4),
                            _dropdownBox(
                              value: widget.availableStandards.contains(_standard) ? _standard : null,
                              items: widget.availableStandards,
                              itemLabel: (s) => l10n.teacherReportsStandardValue(s),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => _standard = v);
                                _loadStudents();
                              },
                            ),
                            const SizedBox(height: 10),
                            Text(l10n.teacherReportsSubjectLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline))),
                            const SizedBox(height: 4),
                            _dropdownBox(
                              value: widget.availableSubjects.contains(_subject) ? _subject : null,
                              items: widget.availableSubjects,
                              itemLabel: (s) => s,
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => _subject = v);
                                if (_selectedStudentId != null) _loadStudentResults(_selectedStudentId!);
                              },
                            ),
                            const SizedBox(height: 10),
                            Text(l10n.teacherReportsStudentLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline))),
                            const SizedBox(height: 4),
                            _studentsLoading
                                ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator(color: AppConstants.primary, strokeWidth: 2)))
                                : _dropdownBox(
                                    value: _selectedStudentId,
                                    items: _students.map((s) => s['user_id'].toString()).toList().cast<String>(),
                                    itemLabel: (uid) {
                                      final s = _students.firstWhere((e) => e['user_id'].toString() == uid, orElse: () => null);
                                      return s?['full_name']?.toString() ?? uid;
                                    },
                                    hint: l10n.teacherReportsChooseStudent,
                                    onChanged: (v) {
                                      setState(() => _selectedStudentId = v);
                                      if (v != null) {
                                        _loadStudentAttendance(v);
                                        _loadStudentResults(v);
                                      }
                                    },
                                  ),
                            const SizedBox(height: 10),
                            ReportPeriodFilter(
                              presets: kModalDatePresets,
                              selectedPreset: _preset,
                              onPresetChanged: _applyPreset,
                              startDate: _start,
                              endDate: _end,
                              onStartChanged: (d) => setState(() => _start = d),
                              onEndChanged: (d) => setState(() => _end = d),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      if (_attendanceLoading)
                        const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
                      else if (student == null || stats == null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              const Icon(Icons.person_outline_rounded, size: 48, color: AppConstants.outlineVariant),
                              const SizedBox(height: 10),
                              Text(l10n.teacherReportsSelectStudentPrompt, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                            ],
                          ),
                        )
                      else ...[
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.35))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(radius: 22, backgroundColor: AppConstants.primary.withOpacity(0.12), child: Text((student['full_name']?.toString() ?? 'S')[0].toUpperCase(), style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(student['full_name']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                        Text(l10n.teacherReportsStandardPhoneLine(_standard, (student['phone']?.toString().isNotEmpty ?? false) ? student['phone'] : l10n.settingsNotProvided), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => exportReportPdf(
                                        context: context,
                                        title: l10n.teacherReportsIndividualReportTitle(student['full_name']?.toString() ?? ''),
                                        subtitle: l10n.teacherReportsStandardSubjectPeriod(_standard, _subject, dmyDate(_start), dmyDate(_end)),
                                        summary: {
                                          l10n.reportsTotalDays: '${stats.schoolDays}',
                                          l10n.reportsPresentDays: '${stats.present}',
                                          l10n.reportsAbsentDays: '${stats.absent}',
                                          l10n.reportsAttendanceRate: '${stats.rate}%',
                                          l10n.teacherReportsTestAverage: testRows.isNotEmpty ? '${averagePercentage(testRows)}%' : l10n.teacherAttendanceNA,
                                        },
                                        tables: [
                                          PdfTableSection(heading: l10n.reportsMonthlyBreakdownHeading, columns: [l10n.reportsColMonth, l10n.reportsTotalDays, l10n.reportsColPresent, l10n.reportsColAbsent, l10n.reportsColRate], rows: breakdown.map((m) => [m.monthName, '${m.totalDays}', '${m.present}', '${m.absent}', '${m.rate}%']).toList()),
                                          PdfTableSection(heading: l10n.teacherReportsTestResultsSubject(_subject), columns: [l10n.teacherReportsColTest, l10n.teacherReportsColType, l10n.teacherReportsColMarks, l10n.teacherReportsColPercentage, l10n.teacherReportsColGrade, l10n.teacherReportsColDate], rows: testRows.map((t) => [t.testTitle, t.testType, '${t.marksObtained}/${t.totalMarks}', '${t.percentage}%', t.gradeLetter, t.testDate]).toList()),
                                        ],
                                        filename: 'individual_report_${student['full_name']}.pdf',
                                      ),
                                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                                      label: Text(l10n.reportsExportPdf, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                      style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => exportReportCsv(
                                        context,
                                        filename: 'individual_report_${student['full_name']}.csv',
                                        csvContent: buildIndividualReportCsv(
                                          name: student['full_name']?.toString() ?? '',
                                          phone: student['phone']?.toString() ?? l10n.settingsNotProvided,
                                          stats: stats,
                                          start: _start,
                                          end: _end,
                                          breakdown: breakdown,
                                          testRows: testRows,
                                        ),
                                      ),
                                      icon: const Icon(Icons.table_view_rounded, size: 14),
                                      label: Text(l10n.reportsExportCsv, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                      style: OutlinedButton.styleFrom(foregroundColor: AppConstants.primary, side: const BorderSide(color: AppConstants.primary), padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceLg),
                        ReportStatGrid(stats: stats),
                        if (stats.rate < 75) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          AttentionBanner(message: l10n.teacherReportsAttendanceBelow75Student),
                        ],
                        const SizedBox(height: AppConstants.spaceLg),
                        Text(l10n.teacherReportsTestResultsSubject(_subject), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                        const SizedBox(height: 10),
                        if (_resultsLoading)
                          const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Center(child: CircularProgressIndicator(color: AppConstants.primary, strokeWidth: 2)))
                        else if (testRows.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(AppConstants.spaceLg),
                            decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                            child: Center(child: Text(l10n.teacherReportsNoTestResultsForStudent(_subject), style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                          )
                        else ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppConstants.amber.withOpacity(0.08), borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.amber.withOpacity(0.25))),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(l10n.teacherReportsAverageScore, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                Text('${averagePercentage(testRows)}%', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppConstants.amber))),
                              ],
                            ),
                          ),
                          ...testRows.map((t) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(t.testTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                          Text('${t.testType.isNotEmpty ? '${t.testType} • ' : ''}${t.testDate}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('${t.marksObtained.toStringAsFixed(0)}/${t.totalMarks.toStringAsFixed(0)}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                        Text('${t.percentage}% • ${t.gradeLetter}', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: t.percentage < 40 ? AppConstants.error : AppConstants.emerald))),
                                      ],
                                    ),
                                  ],
                                ),
                              )),
                        ],
                        const SizedBox(height: AppConstants.spaceLg),
                        MonthlyBreakdownSection(breakdown: breakdown),
                        const SizedBox(height: AppConstants.spaceLg),
                        CalendarPatternSection(dateStatusMap: stats.dateStatusMap, start: _start, end: _end),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dropdownBox({required String? value, required List<String> items, required String Function(String) itemLabel, String? hint, required ValueChanged<String?> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: hint != null ? Text(hint, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant))) : null,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
          items: items.map((v) => DropdownMenuItem(value: v, child: Text(itemLabel(v), overflow: TextOverflow.ellipsis))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
