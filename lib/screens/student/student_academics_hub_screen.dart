import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import 'student_study_material_screen.dart';
import 'student_tests_screen.dart';
import 'student_results_screen.dart';
import 'student_reports_screen.dart';
import 'student_schedule_screen.dart';
import 'student_homework_screen.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class StudentAcademicsHubScreen extends StatelessWidget {
  const StudentAcademicsHubScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.academics),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.academicHubTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: AppConstants.spaceMd,
          crossAxisSpacing: AppConstants.spaceMd,
          childAspectRatio: 1.1,
          children: [
            _tile(
              context,
              icon: Icons.library_books_rounded,
              label: l10n.academicHubStudyMaterial,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentStudyMaterialScreen())),
            ),
            _tile(
              context,
              icon: Icons.quiz_rounded,
              label: l10n.academicHubTestsAnswerKeys,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTestsScreen())),
            ),
            _tile(
              context,
              icon: Icons.grade_rounded,
              label: l10n.academicHubGradesResults,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentResultsScreen())),
            ),
            _tile(
              context,
              icon: Icons.bar_chart_rounded,
              label: l10n.academicHubPerformanceReports,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentReportsScreen())),
            ),
            _tile(
              context,
              icon: Icons.calendar_month_rounded,
              label: l10n.academicHubLectureCalendar,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentScheduleScreen())),
            ),
            _tile(
              context,
              icon: Icons.assignment_rounded,
              label: l10n.academicHubHomework,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentHomeworkScreen())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppConstants.onPrimaryContainer, size: 20),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              label,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
            ),
          ],
        ),
      ),
    );
  }
}
