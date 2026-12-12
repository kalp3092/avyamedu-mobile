import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/week_strip_calendar.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

class TeacherScheduleScreen extends StatefulWidget {
  const TeacherScheduleScreen({Key? key}) : super(key: key);

  @override
  State<TeacherScheduleScreen> createState() => _TeacherScheduleScreenState();
}

class _TeacherScheduleScreenState extends State<TeacherScheduleScreen> {
  bool _isLoading = false;
  List<dynamic> _schedules = [];
  DateTime _selectedDate = DateTime.now();
  String _classFilter = '';

  List<String> _subjects = [];

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    _classFilter = user?.assignedClasses?.isNotEmpty == true ? user!.assignedClasses!.first : '';
    _subjects = user?.subjects ?? [];
    _fetchSchedules();
  }

  Future<void> _fetchSchedules() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.get('/schedules', params: {'grade': _classFilter});
      if (res.statusCode == 200) {
        setState(() => _schedules = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load schedules: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  List<dynamic> _eventsForDay(DateTime day) {
    return _schedules.where((ev) {
      final start = DateTime.tryParse(ev['start_time']?.toString() ?? '');
      return start != null && _isSameDay(start, day);
    }).toList();
  }

  String _formatTime(String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return '';
    final local = dt.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  Future<void> _deleteEvent(String id) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.delete('/schedules/$id');
      _fetchSchedules();
    } catch (e) {
      print('Failed to delete schedule: $e');
    }
  }

  Future<void> _openEventForm({Map<String, dynamic>? existing}) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: existing?['title']?.toString() ?? '');
    final roomController = TextEditingController(text: existing?['room']?.toString() ?? '');
    String subject = existing?['subject']?.toString() ?? (_subjects.isNotEmpty ? _subjects.first : '');
    DateTime date = existing != null ? (DateTime.tryParse(existing['start_time']?.toString() ?? '') ?? _selectedDate) : _selectedDate;
    TimeOfDay startTime = existing != null
        ? TimeOfDay.fromDateTime((DateTime.tryParse(existing['start_time']?.toString() ?? '') ?? DateTime.now()).toLocal())
        : const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = existing != null
        ? TimeOfDay.fromDateTime((DateTime.tryParse(existing['end_time']?.toString() ?? '') ?? DateTime.now()).toLocal())
        : const TimeOfDay(hour: 10, minute: 0);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceLg, AppConstants.spaceLg, AppConstants.spaceLg),
                decoration: const BoxDecoration(
                  color: AppConstants.surfaceContainerLowest,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing != null ? l10n.teacherScheduleEditLecture : l10n.teacherScheduleAddLecture,
                        style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          label: Text.rich(TextSpan(text: l10n.teacherScheduleLectureTitle, children: const [
                            TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                          ])),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      DropdownButtonFormField<String>(
                        value: subject,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.teacherStudyMaterialSubjectLabel),
                        items: _subjects.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
                        onChanged: (v) => setModalState(() => subject = v ?? subject),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 365)));
                          if (picked != null) setModalState(() => date = picked);
                        },
                        child: Text('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final picked = await showTimePicker(context: ctx, initialTime: startTime);
                                if (picked != null) setModalState(() => startTime = picked);
                              },
                              child: Text(l10n.teacherScheduleStartLabel(startTime.format(ctx))),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final picked = await showTimePicker(context: ctx, initialTime: endTime);
                                if (picked != null) setModalState(() => endTime = picked);
                              },
                              child: Text(l10n.teacherScheduleEndLabel(endTime.format(ctx))),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextField(controller: roomController, decoration: InputDecoration(labelText: l10n.teacherScheduleRoomOptional)),
                      const SizedBox(height: AppConstants.spaceLg),
                      ElevatedButton(
                        onPressed: () async {
                          if (titleController.text.trim().isEmpty) return;
                          final apiService = Provider.of<ApiService>(ctx, listen: false);
                          final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                          final startIso = '${dateStr}T${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}:00Z';
                          final endIso = '${dateStr}T${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}:00Z';
                          final payload = {
                            'title': titleController.text.trim(),
                            'subject': subject,
                            'grade': _classFilter,
                            'start_time': startIso,
                            'end_time': endIso,
                            'room': roomController.text.trim(),
                          };
                          try {
                            if (existing != null) {
                              await apiService.put('/schedules/${existing['id']}', payload);
                            } else {
                              await apiService.post('/schedules', payload);
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            print('Failed to save schedule: $e');
                          }
                        },
                        child: Text(existing != null ? l10n.teacherScheduleSaveChanges : l10n.teacherScheduleScheduleLecture, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold))),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) _fetchSchedules();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final user = Provider.of<AuthProvider>(context).user;
    final classOptions = user?.assignedClasses ?? [];

    final selectedEvents = _eventsForDay(_selectedDate);

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.scheduleLectureCalendarTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchSchedules,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Class picker
              if (classOptions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant)),
                  child: Center(child: Text(l10n.teacherScheduleNoClassesAssigned, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                    border: Border.all(color: AppConstants.outlineVariant),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: classOptions.contains(_classFilter) ? _classFilter : classOptions.first,
                      isExpanded: true,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                      items: classOptions.map((c) => DropdownMenuItem(value: c, child: Text(l10n.studyMaterialClassLabel(c), overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
                      onChanged: (v) {
                        setState(() => _classFilter = v ?? _classFilter);
                        _fetchSchedules();
                      },
                    ),
                  ),
                ),
              const SizedBox(height: AppConstants.spaceMd),

              WeekStripCalendar(
                selectedDate: _selectedDate,
                onDateSelected: (date) => setState(() => _selectedDate = date),
                dotColorForDay: (day) => _eventsForDay(day).isNotEmpty ? AppConstants.primary : null,
              ),
              const SizedBox(height: AppConstants.spaceLg),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.scheduleForDate('${_selectedDate.day} ${DateFormat.MMM(locale).format(_selectedDate)}'),
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppConstants.onSurface, letterSpacing: 0.2)),
                  ),
                  TextButton.icon(
                    onPressed: (classOptions.isEmpty || _subjects.isEmpty)
                        ? () => ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.teacherScheduleNeedClassSubject)),
                            )
                        : () => _openEventForm(),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(l10n.teacherScheduleAddEvent, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              if (_isLoading)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()))
              else if (selectedEvents.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant)),
                  child: Center(child: Text(l10n.scheduleNoLectures, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                )
              else
                ...selectedEvents.map((ev) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: AppConstants.primaryContainer, borderRadius: BorderRadius.circular(6)),
                                    child: Text(ev['subject']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: AppConstants.onPrimaryContainer))),
                                  ),
                                  if ((ev['room']?.toString() ?? '').isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(l10n.scheduleRoomLabel(ev['room'].toString()), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppConstants.outline))),
                                  ],
                                ],
                              ),
                              Text('${_formatTime(ev['start_time'])} - ${_formatTime(ev['end_time'])}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppConstants.primary))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(ev['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _openEventForm(existing: ev),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 16, color: AppConstants.error),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _deleteEvent(ev['id'].toString()),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
