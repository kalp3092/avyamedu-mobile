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

class StudentScheduleScreen extends StatefulWidget {
  const StudentScheduleScreen({Key? key}) : super(key: key);

  @override
  State<StudentScheduleScreen> createState() => _StudentScheduleScreenState();
}

class _StudentScheduleScreenState extends State<StudentScheduleScreen> {
  bool _isLoading = false;
  List<dynamic> _schedules = [];
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchSchedules();
  }

  Future<void> _fetchSchedules({bool forceRefresh = false}) async {
    if (forceRefresh || _schedules.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.grade == null || user?.section == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final res = await apiService.getCached(
        '/schedules',
        params: {'grade': '${user!.grade}-${user.section}'},
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _schedules = cached;
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final selectedEvents = _eventsForDay(_selectedDate);

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.schedule),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.scheduleLectureCalendarTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchSchedules(forceRefresh: true),
        color: AppConstants.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WeekStripCalendar(
                selectedDate: _selectedDate,
                onDateSelected: (date) => setState(() => _selectedDate = date),
                dotColorForDay: (day) => _eventsForDay(day).isNotEmpty ? AppConstants.primary : null,
              ),
              const SizedBox(height: AppConstants.spaceLg),

              Text(
                l10n.scheduleForDate('${_selectedDate.day} ${DateFormat.MMM(locale).format(_selectedDate)}'),
                style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppConstants.onSurface, letterSpacing: 0.2)),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              if (_isLoading)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
              else if (selectedEvents.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                  child: Center(child: Text(l10n.scheduleNoLectures, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                )
              else
                ...selectedEvents.map((ev) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                      child: Text(ev['subject']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: AppConstants.primary))),
                                    ),
                                    if ((ev['room']?.toString() ?? '').isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(l10n.scheduleRoomLabel(ev['room'].toString()), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppConstants.outline))),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(ev['title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                const SizedBox(height: 2),
                                Text(l10n.scheduleProfLabel(ev['teacher_name']?.toString() ?? ''), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.outline))),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                            child: Text('${_formatTime(ev['start_time'])} - ${_formatTime(ev['end_time'])}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppConstants.primary))),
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
