import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../utils/notification_l10n.dart';

Future<void> showAbsenceDetailsSheet(
  BuildContext context, {
  required String studentId,
  String? filterDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AbsenceDetailsSheet(
      studentId: studentId,
      filterDate: filterDate,
    ),
  );
}

class AbsenceDetailsSheet extends StatefulWidget {
  final String studentId;
  final String? filterDate;

  const AbsenceDetailsSheet({
    super.key,
    required this.studentId,
    this.filterDate,
  });

  @override
  State<AbsenceDetailsSheet> createState() => _AbsenceDetailsSheetState();
}

class _AbsenceDetailsSheetState extends State<AbsenceDetailsSheet> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _absences = [];

  @override
  void initState() {
    super.initState();
    _fetchAbsences();
  }

  Future<void> _fetchAbsences() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final params = <String, String>{
        'student_id': widget.studentId,
        'status': 'absent',
      };
      if (widget.filterDate != null && widget.filterDate!.isNotEmpty) {
        params['date'] = widget.filterDate!;
      }
      final res = await apiService.get('/attendance', params: params);
      if (!mounted) return;
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = (decoded is List ? decoded : <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((r) => (r['status']?.toString().toLowerCase() ?? 'absent') == 'absent')
            .toList();
        list.sort((a, b) {
          final da = (a['date'] ?? '').toString();
          final db = (b['date'] ?? '').toString();
          final cmp = db.compareTo(da);
          if (cmp != 0) return cmp;
          return (b['created_at'] ?? '').toString().compareTo((a['created_at'] ?? '').toString());
        });
        setState(() {
          _absences = list;
          _loading = false;
        });
      } else {
        setState(() {
          _error = AppLocalizations.of(context).absenceDetailsLoadError;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).absenceDetailsLoadError;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final langCode = Provider.of<AuthProvider>(context).currentLanguage;
    final maxH = MediaQuery.sizeOf(context).height * 0.8;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: AppConstants.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppConstants.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.event_busy_rounded, color: AppConstants.error, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.absenceDetailsTitle,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppConstants.onSurface,
                          ),
                        ),
                        Text(
                          l10n.absenceDetailsSubtitle,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppConstants.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_loading && _absences.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppConstants.errorContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        l10n.absenceDetailsTotalCount(_absences.length),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppConstants.onErrorContainer,
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppConstants.onSurfaceVariant),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppConstants.outlineVariant),
            Flexible(
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator(color: AppConstants.primary)),
                    )
                  : _error != null
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_rounded, size: 36, color: AppConstants.error),
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppConstants.onSurface),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton(
                                onPressed: _fetchAbsences,
                                child: Text(l10n.commonTryAgain),
                              ),
                            ],
                          ),
                        )
                      : _absences.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.verified_rounded, size: 44, color: AppConstants.emerald),
                                  const SizedBox(height: 12),
                                  Text(
                                    l10n.absenceDetailsEmpty,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppConstants.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.all(16),
                              itemCount: _absences.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, idx) {
                                final item = _absences[idx];
                                final subject = (item['subject']?.toString().trim().isNotEmpty ?? false)
                                    ? item['subject'].toString().trim()
                                    : l10n.commonGeneralSubject;
                                final grade = item['grade']?.toString() ?? '';
                                final section = item['section']?.toString() ?? '';
                                final classLabel = (item['class_label']?.toString().trim().isNotEmpty ?? false)
                                    ? item['class_label'].toString().trim()
                                    : (grade.isNotEmpty ? '$grade${section.isNotEmpty ? '-$section' : ''}' : l10n.teacherAttendanceNA);
                                final teacher = (item['assigned_teacher_name']?.toString().trim().isNotEmpty ?? false)
                                    ? item['assigned_teacher_name'].toString().trim()
                                    : ((item['teacher_name']?.toString().trim().isNotEmpty ?? false)
                                        ? item['teacher_name'].toString().trim()
                                        : l10n.commonTeacherFallback);
                                final dateTimeStr = NotificationL10n.formatAbsenceDateTime(
                                  item['date']?.toString(),
                                  item['created_at']?.toString(),
                                  langCode,
                                );

                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppConstants.background,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppConstants.error.withValues(alpha: 0.25)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              subject,
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: AppConstants.onSurface,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppConstants.errorContainer,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              l10n.teacherAttendanceAbsentLabel,
                                              style: GoogleFonts.inter(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: AppConstants.onErrorContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      _detailRow(Icons.schedule_rounded, l10n.absenceDetailsDateTime, dateTimeStr),
                                      const SizedBox(height: 6),
                                      _detailRow(Icons.class_outlined, l10n.absenceDetailsClass, l10n.settingsClassLabel(classLabel)),
                                      const SizedBox(height: 6),
                                      _detailRow(Icons.person_outline_rounded, l10n.absenceDetailsTeacher, teacher),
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

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppConstants.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppConstants.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppConstants.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
