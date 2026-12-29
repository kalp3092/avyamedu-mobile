import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants.dart';
import '../../constants/complaint_data.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/week_strip_calendar.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String _viewMode = 'students'; // students | my

  // ---- Student Attendance (marking) state ----
  DateTime _selectedDate = DateTime.now();
  List<String> _assignedClasses = [];
  List<String> _subjects = [];
  late String _selectedClass;
  late String _selectedSubject;
  List<dynamic> _students = [];
  List<dynamic> _leavesList = []; // approved leaves, used for the long-absence alert in the student sheet
  Map<String, String> _attendanceStates = {}; // user_id -> present|absent|late
  Map<String, List<String>> _studentComplaints = {}; // user_id -> list of complaint tags
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _message;
  bool _messageIsSuccess = false;
  // Whether attendance has already been recorded for the selected date/class/subject
  bool _attendanceTaken = false;
  // Guards against a slower, older fetch (e.g. from rapidly tapping through
  // dates) resolving after a newer one and overwriting state with stale data.
  int _requestSeq = 0;

  // ---- Leave Requests (personal) state ----
  List<dynamic> _leaves = [];
  bool _personalLoading = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user?.assignedClasses != null && user!.assignedClasses!.isNotEmpty) {
      _assignedClasses = List<String>.from(user.assignedClasses!);
    }
    if (user?.subjects != null && user!.subjects!.isNotEmpty) {
      _subjects = List<String>.from(user.subjects!);
    } else if (_assignedClasses.isNotEmpty) {
      _subjects = ['General'];
    }
    _selectedClass = _assignedClasses.isNotEmpty ? _assignedClasses.first : '';
    _selectedSubject = _subjects.isNotEmpty ? _subjects.first : '';
    if (_selectedClass.isNotEmpty && _selectedSubject.isNotEmpty) {
      _fetchStudentsAndAttendance();
    } else {
      _loadFallbackAssignments();
    }
  }

  Future<void> _loadFallbackAssignments() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.refreshProfile();
    final user = auth.user;
    if (mounted && user != null) {
      if ((user.assignedClasses ?? []).isNotEmpty) {
        _assignedClasses = List<String>.from(user.assignedClasses!);
      }
      if ((user.subjects ?? []).isNotEmpty) {
        _subjects = List<String>.from(user.subjects!);
      }
    }
    if (_assignedClasses.isEmpty || _subjects.isEmpty) {
      final apiService = Provider.of<ApiService>(context, listen: false);
      try {
        final classesRes = await apiService.get('/classes');
        if (classesRes.statusCode == 200) {
          final list = jsonDecode(classesRes.body) as List;
          if (_assignedClasses.isEmpty) {
            _assignedClasses = list.map((c) => '${c['grade']}-${c['section']}').toSet().toList();
          }
        }
        if (_subjects.isEmpty) {
          final teachersRes = await apiService.get('/teachers');
          if (teachersRes.statusCode == 200) {
            final tList = jsonDecode(teachersRes.body) as List;
            final subjs = <String>{};
            for (final t in tList) {
              for (final s in (t['subjects'] as List? ?? [])) {
                subjs.add(s.toString());
              }
            }
            if (subjs.isNotEmpty) _subjects = subjs.toList();
          }
        }
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        if (_selectedClass.isEmpty && _assignedClasses.isNotEmpty) _selectedClass = _assignedClasses.first;
        if (_selectedSubject.isEmpty && _subjects.isNotEmpty) _selectedSubject = _subjects.first;
      });
      if (_selectedClass.isNotEmpty && _selectedSubject.isNotEmpty && _students.isEmpty) {
        _fetchStudentsAndAttendance();
      }
    }
  }

  bool _listsDiffer(List<String> a, List<String> b) => a.join('|') != b.join('|');

  // AuthProvider keeps the cached profile fresh on its own (a boot-time
  // check, a background poll, and a refresh on app resume) — this just picks
  // up whatever it lands on, e.g. a class assigned to this teacher after
  // their session started, without this screen needing its own fetch logic.
  void _syncAssignmentsFromUser(UserProfile? user) {
    final liveClasses = (user?.assignedClasses?.isNotEmpty ?? false) ? user!.assignedClasses! : _assignedClasses;
    final rawLiveSubjects = (user?.subjects?.isNotEmpty ?? false) ? user!.subjects! : _subjects;
    final liveSubjects = rawLiveSubjects.isNotEmpty ? rawLiveSubjects : (liveClasses.isNotEmpty ? ['General'] : <String>[]);
    final classesChanged = _listsDiffer(liveClasses, _assignedClasses);
    final subjectsChanged = _listsDiffer(liveSubjects, _subjects);
    if (!classesChanged && !subjectsChanged && _students.isNotEmpty) return;

    _assignedClasses = liveClasses;
    _subjects = liveSubjects;
    final wasEmpty = _selectedClass.isEmpty || _selectedSubject.isEmpty;
    final needsClassReset = !_assignedClasses.contains(_selectedClass);
    final needsSubjectReset = !_subjects.contains(_selectedSubject);
    if (needsClassReset || wasEmpty) _selectedClass = _assignedClasses.isNotEmpty ? _assignedClasses.first : '';
    if (needsSubjectReset || wasEmpty) _selectedSubject = _subjects.isNotEmpty ? _subjects.first : '';

    if ((needsClassReset || needsSubjectReset || wasEmpty || _students.isEmpty) &&
        _selectedClass.isNotEmpty &&
        _selectedSubject.isNotEmpty &&
        !_isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _students.isEmpty && !_isLoading) _fetchStudentsAndAttendance();
      });
    }
  }

  String get _dateStr => '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

  Future<void> _fetchStudentsAndAttendance() async {
    final seq = ++_requestSeq;
    setState(() {
      _isLoading = true;
      _message = null;
    });
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final parts = _selectedClass.split('-');
      final grade = parts[0];
      final section = parts.length > 1 ? parts[1] : '';

      // Scoped to this exact class+subject; the backend 403s if this teacher
      // isn't actually assigned to teach this subject in this class.
      final studRes = await apiService.get('/students', params: {'grade': grade, 'section': section, 'subject': _selectedSubject});
      if (seq != _requestSeq) return;

      if (studRes.statusCode == 403) {
        final body = jsonDecode(studRes.body);
        setState(() {
          _students = [];
          _attendanceStates = {};
          _messageIsSuccess = false;
          _message = body['detail']?.toString() ?? AppLocalizations.of(context).teacherAttendanceNotAssigned(_selectedSubject, _selectedClass);
        });
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final studentList = studRes.statusCode == 200 ? jsonDecode(studRes.body) as List : [];

      final attRes = await apiService.get('/attendance', params: {'grade': grade, 'section': section, 'subject': _selectedSubject, 'date': _dateStr});
      if (seq != _requestSeq) return;
      final attRecords = attRes.statusCode == 200 ? jsonDecode(attRes.body) as List : [];
      // A submitted lecture always writes one record per roster student, so
      // any existing record for this date/class/subject means it's locked.
      final attendanceTaken = attRecords.isNotEmpty;

      final leavesRes = await apiService.get('/leave', params: {'status': 'approved'});
      if (seq != _requestSeq) return;
      final leavesList = leavesRes.statusCode == 200 ? jsonDecode(leavesRes.body) as List : [];

      final states = <String, String>{};
      final complaintsMap = <String, List<String>>{};
      for (final s in studentList) {
        final uid = s['user_id'].toString();
        final record = attRecords.firstWhere((r) => r['student_id'] == uid, orElse: () => null);
        states[uid] = record != null ? record['status'].toString() : 'present';
        if (record != null && record['complaint_text'] != null && record['complaint_text'].toString().trim().isNotEmpty) {
          complaintsMap[uid] = record['complaint_text'].toString().split('\n').where((l) => l.trim().isNotEmpty).toList();
        }
      }

      if (seq != _requestSeq) return;
      setState(() {
        _students = studentList;
        _attendanceStates = states;
        _studentComplaints = complaintsMap;
        _leavesList = leavesList;
        _attendanceTaken = attendanceTaken;
      });
    } catch (e) {
      if (seq != _requestSeq) return;
      print('Failed to load attendance marking data: $e');
      if (mounted) setState(() { _messageIsSuccess = false; _message = AppLocalizations.of(context).teacherAttendanceLoadError; });
    }
    if (mounted && seq == _requestSeq) setState(() => _isLoading = false);
  }

  Future<void> _fetchPersonalAttendance() async {
    setState(() => _personalLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) {
      setState(() => _personalLoading = false);
      return;
    }
    try {
      final res = await apiService.get('/leave', params: {'user_id': user.id});
      if (res.statusCode == 200) {
        setState(() => _leaves = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load leave history: $e');
    }
    if (mounted) setState(() => _personalLoading = false);
  }

  Future<void> _submitAttendance() async {
    if (_students.isEmpty || _attendanceTaken) return;
    setState(() {
      _isSubmitting = true;
      _message = null;
    });
    final apiService = Provider.of<ApiService>(context, listen: false);
    final parts = _selectedClass.split('-');

    try {
      final entries = _attendanceStates.entries.map((e) {
        final uid = e.key;
        final complaints = _studentComplaints[uid] ?? [];
        return {
          'student_id': uid,
          'status': e.value,
          'has_complaint': complaints.isNotEmpty ? 1 : 0,
          'complaints': complaints,
          'complaint_text': complaints.join('\n'),
        };
      }).toList();
      final res = await apiService.post('/attendance', {
        'date': _dateStr,
        'grade': parts[0],
        'section': parts.length > 1 ? parts[1] : '',
        'subject': _selectedSubject,
        'entries': entries,
      });
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          _attendanceTaken = true;
          _messageIsSuccess = true;
          _message = AppLocalizations.of(context).teacherAttendanceSubmitSuccess;
        });
      } else {
        throw Exception('Status ${res.statusCode}');
      }
    } catch (e) {
      print('Failed to submit attendance: $e');
      if (mounted) setState(() { _messageIsSuccess = false; _message = AppLocalizations.of(context).teacherAttendanceSubmitFailed; });
    }
    if (mounted) setState(() => _isSubmitting = false);
  }

  void _toggleStatus(String userId, String status) {
    setState(() => _attendanceStates[userId] = status);
  }

  // Whether a student is on approved leave for the currently viewed date, and
  // how many consecutive days (inclusive of the leave's start date) — mirrors
  // TeacherAttendance.jsx's getLeaveInfo on the website.
  Map<String, dynamic> _getLeaveInfo(String studentUserId) {
    final today = _dateStr;
    dynamic leave;
    for (final l in _leavesList) {
      if (l['user_id']?.toString() == studentUserId && today.compareTo(l['start_date'].toString()) >= 0 && today.compareTo(l['end_date'].toString()) <= 0) {
        leave = l;
        break;
      }
    }
    if (leave == null) return {'isOnLeave': false, 'daysSince': 0, 'leave': null};
    final start = DateTime.tryParse(leave['start_date'].toString());
    final daysSince = start != null ? _selectedDate.difference(start).inDays + 1 : 1;
    return {'isOnLeave': true, 'daysSince': daysSince, 'leave': leave};
  }

  Future<void> _openStudentSheet(dynamic student) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    Map<String, dynamic>? stats;
    try {
      final res = await apiService.get('/students/${student['id']}/stats');
      if (res.statusCode == 200) stats = jsonDecode(res.body);
    } catch (e) {
      print('Failed to load student stats: $e');
    }

    final prefs = await SharedPreferences.getInstance();
    final savedNote = prefs.getString('note_${student['id']}') ?? '';
    final leaveInfo = _getLeaveInfo(student['user_id'].toString());
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.id ?? '';

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentDetailSheet(
        student: student,
        stats: stats,
        leaveInfo: leaveInfo,
        initialNote: savedNote,
        onSaveNote: (text) async {
          final p = await SharedPreferences.getInstance();
          await p.setString('note_${student['id']}', text);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppLocalizations.of(context).teacherAttendanceRemarksUpdated(student['full_name']?.toString() ?? ''))),
            );
          }
        },
        onCall: () async {
          final phone = student['phone']?.toString();
          if (phone == null || phone.isEmpty) return;
          final uri = Uri(scheme: 'tel', path: phone);
          if (await canLaunchUrl(uri)) await launchUrl(uri);
        },
        onChat: () {
          Navigator.pop(context);
          final ids = [currentUserId, student['user_id'].toString()]..sort();
          Navigator.pushNamed(context, '/chat/conversation', arguments: {
            'conversation_id': ids.join('__'),
            'other_user_name': student['full_name']?.toString() ?? '',
          });
        },
      ),
    );
  }

  void _openAddComplaintSheet(dynamic student) {
    final l10n = AppLocalizations.of(context);
    final uid = student['user_id']?.toString() ?? student['id']?.toString() ?? '';
    final studentName = student['full_name']?.toString() ?? student['name']?.toString() ?? l10n.studentDashStudentFallback;
    final roll = student['roll_number']?.toString() ?? '';

    // Selected complaints set
    final currentComplaints = Set<String>.from(_studentComplaints[uid] ?? []);

    // Extract any existing custom complaint
    String existingCustom = '';
    for (final c in currentComplaints) {
      if (c.startsWith('Custom: ')) {
        existingCustom = c.replaceFirst('Custom: ', '');
      } else if (!ComplaintData.categories.any((cat) => cat.items.any((item) => c.contains(item.textEn)))) {
        existingCustom = c;
      }
    }
    // Remove custom note from preset set
    currentComplaints.removeWhere((c) => c.startsWith('Custom: ') || c == existingCustom);
    final otherController = TextEditingController(text: existingCustom);

    // Map icons for each category
    final categoryIcons = <String, IconData>{
      'behaviour': Icons.psychology_outlined,
      'uniform': Icons.checkroom_outlined,
      'homework': Icons.menu_book_outlined,
      'classwork': Icons.edit_note_outlined,
      'academic': Icons.trending_up_rounded,
      'attendance': Icons.schedule_rounded,
    };

    final langCode = Localizations.localeOf(context).languageCode;
    final isGu = langCode == 'gu';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset > 0 ? bottomInset + 16 : 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.settingsMenuComplaintsTitle,
                              style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.bold, color: const Color(0xFF111827)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$studentName · ${l10n.resultsRollLabel(roll.isNotEmpty ? roll : '-')}',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      ),
                      if (currentComplaints.isNotEmpty || otherController.text.trim().isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              currentComplaints.clear();
                              otherController.clear();
                            });
                          },
                          child: Text(
                            l10n.studentComplaintsClear,
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFFEF4444)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...ComplaintData.categories.map((cat) {
                            final catIcon = categoryIcons[cat.id] ?? Icons.label_outline;
                            final selectedInCat = cat.items.where((it) {
                              final fullKey = '${it.textEn} (${it.textGu})';
                              return currentComplaints.contains(fullKey) || currentComplaints.contains(it.textEn);
                            }).length;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAFAFA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selectedInCat > 0 ? const Color(0xFF10B981).withOpacity(0.3) : const Color(0xFFE5E7EB),
                                  width: selectedInCat > 0 ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Category Header
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: selectedInCat > 0 ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(catIcon, size: 16, color: selectedInCat > 0 ? const Color(0xFF047857) : const Color(0xFF4B5563)),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                isGu ? cat.titleGu : cat.titleEn,
                                                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937)),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selectedInCat > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF10B981),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '$selectedInCat',
                                              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1, color: Color(0xFFE5E7EB)),
                                  // Sub-items
                                  ...cat.items.map((it) {
                                    final fullKey = '${it.textEn} (${it.textGu})';
                                    final isSelected = currentComplaints.contains(fullKey) || currentComplaints.contains(it.textEn);

                                    return InkWell(
                                      onTap: () {
                                        setSheetState(() {
                                          if (isSelected) {
                                            currentComplaints.remove(fullKey);
                                            currentComplaints.remove(it.textEn);
                                          } else {
                                            currentComplaints.add(fullKey);
                                          }
                                        });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 20,
                                              height: 20,
                                              margin: const EdgeInsets.only(top: 2),
                                              decoration: BoxDecoration(
                                                color: isSelected ? const Color(0xFF10B981) : Colors.transparent,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: isSelected ? const Color(0xFF10B981) : const Color(0xFFD1D5DB),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: isSelected ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    isGu ? it.textGu : it.textEn,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 12.5,
                                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                                      color: isSelected ? const Color(0xFF047857) : const Color(0xFF1F2937),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ],
                              ),
                            );
                          }).toList(),

                          // Category 7: Custom
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: otherController.text.trim().isNotEmpty ? const Color(0xFF10B981).withOpacity(0.3) : const Color(0xFFE5E7EB),
                                width: otherController.text.trim().isNotEmpty ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: otherController.text.trim().isNotEmpty ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(Icons.draw_outlined, size: 16, color: otherController.text.trim().isNotEmpty ? const Color(0xFF047857) : const Color(0xFF4B5563)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isGu ? ComplaintData.customTitleGu : ComplaintData.customTitleEn,
                                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: TextField(
                                    controller: otherController,
                                    maxLines: 3,
                                    onChanged: (_) => setSheetState(() {}),
                                    decoration: InputDecoration(
                                      hintText: isGu ? 'અહીં તમારી ખાસ નોંધ લખો...' : 'Write any custom complaint or remark...',
                                      hintStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)),
                                      contentPadding: const EdgeInsets.all(12),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(color: Color(0xFF10B981), width: 1.5),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                    ),
                                    style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF1F2937)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () {
                      final List<String> finalComplaints = [];
                      for (final cat in ComplaintData.categories) {
                        for (final item in cat.items) {
                          final fullKey = '${item.textEn} (${item.textGu})';
                          if (currentComplaints.contains(fullKey) || currentComplaints.contains(item.textEn)) {
                            finalComplaints.add(fullKey);
                          }
                        }
                      }
                      if (otherController.text.trim().isNotEmpty) {
                        finalComplaints.add('Custom: ${otherController.text.trim()}');
                      }

                      setState(() {
                        _studentComplaints[uid] = finalComplaints;
                      });

                      // If attendance for today was already locked/taken, persist complaint directly
                      if (_attendanceTaken) {
                        final apiService = Provider.of<ApiService>(context, listen: false);
                        final parts = _selectedClass.split('-');
                        apiService.post('/attendance/complaint', {
                          'student_id': uid,
                          'date': _dateStr,
                          'subject': _selectedSubject,
                          'grade': parts[0],
                          'section': parts.length > 1 ? parts[1] : '',
                          'complaint_type': finalComplaints.isEmpty ? '' : 'Teacher Remark',
                          'complaint_text': finalComplaints.join('\n'),
                        });
                      }

                      Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(finalComplaints.isEmpty
                                ? l10n.teacherAttendanceComplaintsCleared(studentName)
                                : l10n.teacherAttendanceComplaintSaved(studentName)),
                            backgroundColor: AppConstants.emerald,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      l10n.studentComplaintsSave,
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // listen: true (the default) — rebuilds whenever AuthProvider refreshes
    // the profile (boot check, background poll, or app-resume), so a class
    // reassignment shows up here live without this screen polling itself.
    _syncAssignmentsFromUser(Provider.of<AuthProvider>(context).user);
    final presentCount = _attendanceStates.values.where((s) => s == 'present').length;
    final absentCount = _attendanceStates.values.where((s) => s == 'absent').length;
    final filteredStudents = _students.where((s) {
      final name = (s['full_name']?.toString() ?? '').toLowerCase();
      final roll = (s['roll_number']?.toString() ?? '').toLowerCase();
      final q = _searchQuery.toLowerCase();
      return name.contains(q) || roll.contains(q);
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.teacherAttendanceTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 6, AppConstants.spaceMd, 4),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Row(
                children: [
                  _modeTab(l10n.teacherAttendanceModeStudents, 'students'),
                  _modeTab(l10n.teacherDashLeaveRequests, 'my'),
                ],
              ),
            ),
          ),
          Expanded(
            child: _viewMode == 'students' ? _buildStudentAttendance(l10n, filteredStudents, presentCount, absentCount) : _buildMyAttendance(l10n),
          ),
        ],
      ),
    );
  }

  Widget _modeTab(String label, String mode) {
    final isActive = _viewMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _viewMode = mode);
          if (mode == 'my' && _leaves.isEmpty) _fetchPersonalAttendance();
        },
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

  Widget _buildStudentAttendance(AppLocalizations l10n, List filteredStudents, int presentCount, int absentCount) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
          child: Column(
            children: [
              WeekStripCalendar(
                compact: true,
                selectedDate: _selectedDate,
                onDateSelected: (date) {
                  setState(() => _selectedDate = date);
                  _fetchStudentsAndAttendance();
                },
              ),
              if (_assignedClasses.isEmpty || _subjects.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(l10n.teacherAttendanceNoClassesAssigned, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                )
              else ...[
                const SizedBox(height: 3),
                SizedBox(
                  height: 30,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _assignedClasses.length,
                    itemBuilder: (context, i) {
                      final cls = _assignedClasses[i];
                      return _chip(cls, _selectedClass == cls, () {
                        setState(() => _selectedClass = cls);
                        _fetchStudentsAndAttendance();
                      });
                    },
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 30,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _subjects.length,
                    itemBuilder: (context, i) {
                      final subj = _subjects[i];
                      return _chip(subj, _selectedSubject == subj, () {
                        setState(() => _selectedSubject = subj);
                        _fetchStudentsAndAttendance();
                      });
                    },
                  ),
                ),
              ],
              const SizedBox(height: 3),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: l10n.teacherAttendanceSearchHint,
                  hintStyle: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant.withOpacity(0.7))),
                  prefixIcon: const Icon(Icons.search, size: 18, color: AppConstants.onSurfaceVariant),
                  isDense: true,
                  filled: true,
                  fillColor: AppConstants.surfaceContainerLowest,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppConstants.outline.withOpacity(0.5), width: 1.2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppConstants.outline.withOpacity(0.5), width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppConstants.primary, width: 1.5),
                  ),
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 3),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _messageIsSuccess ? AppConstants.emerald.withOpacity(0.1) : AppConstants.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                  child: Text(_message!, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _messageIsSuccess ? AppConstants.emerald : AppConstants.primary))),
                ),
              ] else if (!_isLoading && _attendanceTaken) ...[
                const SizedBox(height: 3),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppConstants.emerald.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, size: 15, color: AppConstants.emerald),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.teacherAttendanceAlreadyTaken(_selectedClass, _selectedSubject),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppConstants.emerald)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 2),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
              : filteredStudents.isEmpty
                  ? Center(child: Text(l10n.teacherAttendanceNoStudentsFound, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, 75),
                      itemCount: filteredStudents.length,
                      itemBuilder: (context, index) {
                        final student = filteredStudents[index];
                        final uid = student['user_id'].toString();
                        final status = _attendanceStates[uid] ?? 'present';
                        final complaints = _studentComplaints[uid] ?? [];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GestureDetector(
                                onTap: () => _openStudentSheet(student),
                                behavior: HitTestBehavior.opaque,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: AppConstants.primary.withOpacity(0.1),
                                      backgroundImage: student['avatar'] != null ? NetworkImage(student['avatar']) : null,
                                      child: student['avatar'] == null ? Text((student['full_name']?.toString() ?? 'S')[0].toUpperCase(), style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold)) : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(student['full_name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                          Text(l10n.resultsRollLabel(student['roll_number']?.toString() ?? '-'), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                        ],
                                      ),
                                    ),
                                    _statusButton('P', status == 'present', AppConstants.emerald, _attendanceTaken ? null : () => _toggleStatus(uid, 'present')),
                                    const SizedBox(width: 6),
                                    _statusButton('A', status == 'absent', AppConstants.error, _attendanceTaken ? null : () => _toggleStatus(uid, 'absent')),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _openAddComplaintSheet(student),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: complaints.isEmpty ? const Color(0xFFF3F4F6) : const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: complaints.isEmpty ? const Color(0xFFE5E7EB) : const Color(0xFFF59E0B),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        complaints.isEmpty ? Icons.rate_review_outlined : Icons.warning_amber_rounded,
                                        size: 14,
                                        color: complaints.isEmpty ? const Color(0xFF4B5563) : const Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        complaints.isEmpty ? l10n.teacherAttendanceAddComplaint : l10n.teacherAttendanceAddComplaintCount(complaints.length),
                                        style: GoogleFonts.inter(
                                          textStyle: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: complaints.isEmpty ? const Color(0xFF4B5563) : const Color(0xFFB45309),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd, vertical: 6),
          decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, border: Border(top: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.3)))),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.teacherAttendancePresentLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant))),
                    Text('$presentCount', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.emerald))),
                  ],
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.teacherAttendanceAbsentLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant))),
                    Text('$absentCount', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.error))),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_isSubmitting || _attendanceTaken) ? null : _submitAttendance,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _attendanceTaken ? AppConstants.emerald.withOpacity(0.15) : AppConstants.primary,
                      disabledBackgroundColor: _attendanceTaken ? AppConstants.emerald.withOpacity(0.15) : null,
                      foregroundColor: _attendanceTaken ? AppConstants.emerald : Colors.white,
                      disabledForegroundColor: _attendanceTaken ? AppConstants.emerald : null,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_attendanceTaken) const Icon(Icons.check_circle, size: 15),
                              if (_attendanceTaken) const SizedBox(width: 6),
                              Text(_attendanceTaken ? l10n.teacherAttendanceTaken : l10n.teacherAttendanceSubmit, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMyAttendance(AppLocalizations l10n) {
    final currentRequests = _leaves.where((l) => l['status'] == 'pending').toList();
    final approvedRequests = _leaves.where((l) => l['status'] == 'approved').toList();
    final pastRequests = _leaves.where((l) => l['status'] == 'rejected').toList();

    return _personalLoading
        ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
        : RefreshIndicator(
            onRefresh: _fetchPersonalAttendance,
            color: AppConstants.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _leaveSection(l10n.teacherAttendanceCurrentRequests, Icons.pending_actions_rounded, AppConstants.primary, currentRequests, l10n.teacherAttendanceNoPendingLeave),
                  const SizedBox(height: AppConstants.spaceLg),
                  _leaveSection(l10n.teacherAttendanceApprovedRequests, Icons.check_circle_rounded, AppConstants.emerald, approvedRequests, l10n.teacherAttendanceNoApprovedLeave),
                  const SizedBox(height: AppConstants.spaceLg),
                  _leaveSection(l10n.teacherAttendancePastRequests, Icons.history_rounded, AppConstants.onSurfaceVariant, pastRequests, l10n.teacherAttendanceNoPastLeave),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
  }

  Widget _leaveSection(String title, IconData icon, Color color, List<dynamic> items, String emptyLabel) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Text(title, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: Text('${items.length}', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color))),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
              child: Text(emptyLabel, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
            )
          else
            ...items.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(AppConstants.spaceSm),
                  decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text('${item['leave_type'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                          ),
                          Text(
                            item['start_date'] == item['end_date'] ? '${item['start_date']}' : '${item['start_date']} - ${item['end_date']}',
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${item['reason'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppConstants.onSurface))),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _chip(String label, bool isSelected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppConstants.primary : AppConstants.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: isSelected ? null : Border.all(color: AppConstants.outlineVariant.withOpacity(0.5)),
          ),
          child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppConstants.onSurfaceVariant))),
        ),
      ),
    );
  }

  Widget _statusButton(String label, bool isActive, Color color, VoidCallback? onTap) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.5 : 1,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? color : AppConstants.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isActive ? color : AppConstants.outlineVariant),
          ),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant)),
        ),
      ),
    );
  }
}

// Mirrors the "Detailed Student Profile" bottom sheet on the website's
// mobile view (TeacherAttendance.jsx) — same sections, same data, so a
// teacher sees the identical profile card on both platforms.
class _StudentDetailSheet extends StatefulWidget {
  final dynamic student;
  final Map<String, dynamic>? stats;
  final Map<String, dynamic> leaveInfo;
  final String initialNote;
  final Future<void> Function(String text) onSaveNote;
  final VoidCallback onCall;
  final VoidCallback onChat;

  const _StudentDetailSheet({
    required this.student,
    required this.stats,
    required this.leaveInfo,
    required this.initialNote,
    required this.onSaveNote,
    required this.onCall,
    required this.onChat,
  });

  @override
  State<_StudentDetailSheet> createState() => _StudentDetailSheetState();
}

class _StudentDetailSheetState extends State<_StudentDetailSheet> {
  late final TextEditingController _notesController = TextEditingController(text: widget.initialNote);

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final student = widget.student;
    final stats = widget.stats;
    final isOnLeave = widget.leaveInfo['isOnLeave'] == true;
    final daysSince = widget.leaveInfo['daysSince'] as int? ?? 0;
    final leave = widget.leaveInfo['leave'];

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      margin: const EdgeInsets.fromLTRB(12, 40, 12, 12),
      padding: const EdgeInsets.fromLTRB(AppConstants.spaceLg, AppConstants.spaceSm, AppConstants.spaceLg, AppConstants.spaceLg),
      decoration: BoxDecoration(
        color: AppConstants.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: AppConstants.outlineVariant, borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFECFDF5),
                  backgroundImage: student['avatar'] != null ? NetworkImage(student['avatar']) : null,
                  child: student['avatar'] == null ? Text((student['full_name']?.toString() ?? 'S')[0].toUpperCase(), style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.onSurface, fontSize: 22, fontWeight: FontWeight.bold))) : null,
                ),
                const SizedBox(width: AppConstants.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student['full_name']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                      const SizedBox(height: 2),
                      Text(
                        l10n.teacherAttendanceRollClassLabel(student['roll_number']?.toString() ?? '-', student['grade']?.toString() ?? '', student['section']?.toString() ?? ''),
                        style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppConstants.spaceSm),
                GestureDetector(
                  onTap: widget.onCall,
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(999)),
                    child: const Icon(Icons.call_rounded, size: 17, color: AppConstants.onSurface),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: widget.onChat,
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(999)),
                    child: const Icon(Icons.chat_bubble_rounded, size: 17, color: AppConstants.onSurface),
                  ),
                ),
              ],
            ),
            if (isOnLeave && daysSince > 3) ...[
              const SizedBox(height: AppConstants.spaceLg),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppConstants.error.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.error.withOpacity(0.25))),
                child: Row(
                  children: [
                    const Icon(Icons.sick, color: AppConstants.error, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.teacherAttendanceAbsentSinceDays(daysSince), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppConstants.error))),
                          if (leave != null)
                            Text(l10n.teacherAttendanceOnApprovedLeaveSince(leave['start_date'].toString()), style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.error.withOpacity(0.8)))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppConstants.spaceLg),
            Row(
              children: [
                Expanded(child: _statTile(l10n.teacherAttendanceAttendanceRate, stats != null ? '${stats['attendance_percentage']}%' : l10n.teacherAttendanceNA, const Color(0xFFECFDF5), AppConstants.onSurface)),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    l10n.teacherAttendanceAcademicRank,
                    stats != null ? '${stats['average_score']}' : l10n.teacherAttendanceNA,
                    const Color(0xFFF3F4F6),
                    AppConstants.onSurface,
                    caption: l10n.teacherAttendanceTestsUploaded('${stats != null ? stats['total_tests'] : 0}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherAttendanceFamilyContactInfo, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.teacherAttendanceFather, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant))),
                      Text(student['father_name']?.toString().isNotEmpty == true ? student['father_name'] : l10n.settingsNotProvided, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    ],
                  ),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: AppConstants.outlineVariant.withOpacity(0.4))),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.teacherAttendanceMother, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurfaceVariant))),
                      Text(student['mother_name']?.toString().isNotEmpty == true ? student['mother_name'] : l10n.settingsNotProvided, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Text(l10n.teacherAttendancePrivateNotes, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurface)),
              decoration: InputDecoration(
                hintText: l10n.teacherAttendanceNotesHint,
                hintStyle: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, color: AppConstants.onSurfaceVariant.withOpacity(0.6))),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.4))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.4))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppConstants.primary)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => widget.onSaveNote(_notesController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: const Color(0xFF047857),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(l10n.teacherAttendanceSaveRemarks, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF047857)))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statTile(String label, String value, Color bgColor, Color textColor, {String? caption}) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant, letterSpacing: 0.2)),
          ),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor))),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(caption, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
          ],
        ],
      ),
    );
  }
}
