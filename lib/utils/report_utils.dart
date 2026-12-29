import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/generated/app_localizations.dart';

// Shared calculation helpers for the Performance Reports feature (student
// and teacher/admin screens). Mirrors the client-side attendance math in
// educore-frontend/src/pages/shared/AcademicsHub.jsx (activeTab === 'reports')
// so both platforms compute identical numbers from the same /students and
// /attendance payloads — no backend changes needed.

class DatePreset {
  final String value;
  final String label;
  const DatePreset(this.value, this.label);
}

// Mirrors AcademicsHub.jsx's DATE_PRESETS.
const List<DatePreset> kDatePresets = [
  DatePreset('week', 'Last Week'),
  DatePreset('month', 'Last Month'),
  DatePreset('3months', 'Last 3 Months'),
  DatePreset('joining', 'Since Joining'),
  DatePreset('custom', 'Custom Range'),
];

// Mirrors AcademicsHub.jsx's MODAL_DATE_PRESETS ("Since Joining" doesn't
// apply when looking at another student or a whole class).
const List<DatePreset> kModalDatePresets = [
  DatePreset('week', 'Last Week'),
  DatePreset('month', 'Last Month'),
  DatePreset('3months', 'Last 3 Months'),
  DatePreset('custom', 'Custom Range'),
];

List<DatePreset> localizedDatePresets(AppLocalizations l10n) => [
  DatePreset('week', l10n.reportPresetWeek),
  DatePreset('month', l10n.reportPresetMonth),
  DatePreset('3months', l10n.reportPreset3Months),
  DatePreset('joining', l10n.reportPresetJoining),
  DatePreset('custom', l10n.reportPresetCustom),
];

List<DatePreset> localizedModalDatePresets(AppLocalizations l10n) => [
  DatePreset('week', l10n.reportPresetWeek),
  DatePreset('month', l10n.reportPresetMonth),
  DatePreset('3months', l10n.reportPreset3Months),
  DatePreset('custom', l10n.reportPresetCustom),
];

const List<String> _monthNamesGu = [
  'જાન્યુઆરી', 'ફેબ્રુઆરી', 'માર્ચ', 'એપ્રિલ', 'મે', 'જૂન',
  'જુલાઈ', 'ઓગસ્ટ', 'સપ્ટેમ્બર', 'ઓક્ટોબર', 'નવેમ્બર', 'ડિસેમ્બર'
];
const List<String> _monthShortNamesGu = [
  'જાન્યુ', 'ફેબ્રુ', 'માર્ચ', 'એપ્રિલ', 'મે', 'જૂન',
  'જુલાઈ', 'ઓગસ્ટ', 'સપ્ટે', 'ઓક્ટો', 'નવે', 'ડિસે'
];

String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String dmyDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

const List<String> _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const List<String> _monthShortNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class DateRange {
  final DateTime start;
  final DateTime end;
  const DateRange(this.start, this.end);
}

// Mirrors AcademicsHub.jsx's computePresetRange.
DateRange computePresetRange(String preset, {DateTime? joinDate}) {
  final end = _dateOnly(DateTime.now());
  if (preset == 'joining') return DateRange(joinDate ?? end, end);
  DateTime start;
  if (preset == 'week') {
    start = end.subtract(const Duration(days: 7));
  } else if (preset == 'month') {
    start = DateTime(end.year, end.month - 1, end.day);
  } else if (preset == '3months') {
    start = DateTime(end.year, end.month - 3, end.day);
  } else {
    start = end;
  }
  return DateRange(start, end);
}

double roundToOneDecimal(num n) => (n * 10).round() / 10;

// Collapses possibly-multiple same-day attendance records (e.g. one per
// subject/period) into a single real present/absent status per date.
Map<String, String> buildDayStatusMap(List<dynamic> records) {
  final byDate = <String, List<String>>{};
  for (final r in records) {
    final date = r['date']?.toString();
    if (date == null || date.isEmpty) continue;
    byDate.putIfAbsent(date, () => []).add(r['status']?.toString() ?? '');
  }
  final statusByDate = <String, String>{};
  byDate.forEach((date, statuses) {
    statusByDate[date] = statuses.any((s) => s == 'present' || s == 'late') ? 'present' : 'absent';
  });
  return statusByDate;
}

class ReportStats {
  final int schoolDays;
  final int present;
  final int absent;
  final int noRecord;
  final double rate;
  final Map<String, String> dateStatusMap;
  const ReportStats({required this.schoolDays, required this.present, required this.absent, required this.noRecord, required this.rate, required this.dateStatusMap});
}

// Mirrors getStudentRoleReport / getModalStudentReport.
ReportStats computeReportStats(List<dynamic> records, DateTime start, DateTime end) {
  final s = _dateOnly(start);
  final e = _dateOnly(end);
  final totalDays = e.difference(s).inDays.abs() + 1;
  final inRange = records.where((r) {
    final d = DateTime.tryParse(r['date']?.toString() ?? '');
    if (d == null) return false;
    final dd = _dateOnly(d);
    return !dd.isBefore(s) && !dd.isAfter(e);
  }).toList();
  final dateStatusMap = buildDayStatusMap(inRange);
  final present = dateStatusMap.values.where((v) => v == 'present').length;
  final absent = dateStatusMap.values.where((v) => v == 'absent').length;
  final noRecord = totalDays - (present + absent);
  // A day nobody marked attendance for is treated as a holiday, not a school
  // day the student missed — it's excluded from the rate entirely rather
  // than dragging it down. This also means the rate can never reflect any
  // day before the student had attendance records at all (e.g. before they
  // joined), since no record can exist for a date that predates enrollment.
  final markedDays = present + absent;
  final rate = markedDays > 0 ? roundToOneDecimal(present / markedDays * 100) : 0.0;
  return ReportStats(schoolDays: totalDays, present: present, absent: absent, noRecord: noRecord, rate: rate, dateStatusMap: dateStatusMap);
}

class MonthBreakdown {
  final String monthName;
  final int totalDays;
  final int present;
  final int absent;
  final double rate;
  const MonthBreakdown({required this.monthName, required this.totalDays, required this.present, required this.absent, required this.rate});
}

// Mirrors getMonthlyBreakdown.
List<MonthBreakdown> getMonthlyBreakdown(Map<String, String> dateStatusMap, DateTime start, DateTime end, {String langCode = 'en'}) {
  final s = _dateOnly(start);
  final e = _dateOnly(end);
  final months = <DateTime>[];
  var cur = DateTime(s.year, s.month, 1);
  while (!cur.isAfter(e)) {
    months.add(cur);
    cur = DateTime(cur.year, cur.month + 1, 1);
  }
  final monthList = langCode == 'gu' ? _monthNamesGu : _monthNames;
  return months.map((m) {
    final monthName = '${monthList[m.month - 1]} ${m.year}';
    final firstDayOfMonth = DateTime(m.year, m.month, 1);
    final lastDayOfMonth = DateTime(m.year, m.month + 1, 0);
    final rangeStart = s.isAfter(firstDayOfMonth) ? s : firstDayOfMonth;
    final rangeEnd = e.isBefore(lastDayOfMonth) ? e : lastDayOfMonth;
    final daysCount = rangeEnd.isBefore(rangeStart) ? 0 : rangeEnd.difference(rangeStart).inDays + 1;
    int present = 0;
    int absent = 0;
    var temp = rangeStart;
    while (!temp.isAfter(rangeEnd)) {
      final key = isoDate(temp);
      final status = dateStatusMap[key];
      if (status == 'present') present++;
      if (status == 'absent') absent++;
      temp = temp.add(const Duration(days: 1));
    }
    // A day nobody marked attendance for is a holiday, not a day the student
    // missed — excluded from the rate rather than counted against them,
    // matching computeReportStats/computeClassReport in this same file.
    final markedDays = present + absent;
    final rate = markedDays > 0 ? roundToOneDecimal(present / markedDays * 100) : 0.0;
    return MonthBreakdown(monthName: monthName, totalDays: daysCount, present: present, absent: absent, rate: rate);
  }).toList();
}

class CalendarCell {
  final bool isPadding;
  final int dayNum;
  final String? monthLabel;
  final String status; // present | absent | norecord
  final String dateStr;
  const CalendarCell.padding()
      : isPadding = true,
        dayNum = 0,
        monthLabel = null,
        status = '',
        dateStr = '';
  const CalendarCell({required this.dayNum, required this.monthLabel, required this.status, required this.dateStr}) : isPadding = false;
}

// Mirrors renderReportsCalendarGrid. Dart's DateTime.weekday is Mon=1..Sun=7;
// %7 maps Sun->0..Sat->6 to match JS's getDay() so the padding lines the grid
// up under the same Sun-first weekday header used on the website.
List<CalendarCell> buildCalendarCells(Map<String, String> dateStatusMap, DateTime start, DateTime end, {String langCode = 'en'}) {
  final s = _dateOnly(start);
  final e = _dateOnly(end);
  final cells = <CalendarCell>[];
  final firstWeekdayIndex = s.weekday % 7;
  for (var i = 0; i < firstWeekdayIndex; i++) {
    cells.add(const CalendarCell.padding());
  }
  final monthShorts = langCode == 'gu' ? _monthShortNamesGu : _monthShortNames;
  var cur = s;
  while (!cur.isAfter(e)) {
    final key = isoDate(cur);
    final status = dateStatusMap[key] ?? 'norecord';
    cells.add(CalendarCell(
      dayNum: cur.day,
      monthLabel: cur.day == 1 ? monthShorts[cur.month - 1] : null,
      status: status,
      dateStr: dmyDate(cur),
    ));
    cur = cur.add(const Duration(days: 1));
  }
  return cells;
}

// ---------------------------------------------------------------------------
// Class-wide (teacher/admin) aggregate report
// ---------------------------------------------------------------------------

class StudentReportRow {
  final String id;
  final String userId;
  final String name;
  final String classLabel;
  final double markedRate;
  final double overallRate;
  final int present;
  final int absent;
  final int noRecord;
  final String phone;
  final Map<String, String> dateStatusMap;
  const StudentReportRow({
    required this.id,
    required this.userId,
    required this.name,
    required this.classLabel,
    required this.markedRate,
    required this.overallRate,
    required this.present,
    required this.absent,
    required this.noRecord,
    required this.phone,
    required this.dateStatusMap,
  });
}

class ClassReport {
  final String standardName;
  final int totalStudents;
  final int schoolDays;
  final int totalPresent;
  final double overallRate;
  final Map<String, int> distribution;
  final List<StudentReportRow> students;
  const ClassReport({
    required this.standardName,
    required this.totalStudents,
    required this.schoolDays,
    required this.totalPresent,
    required this.overallRate,
    required this.distribution,
    required this.students,
  });
}

// Mirrors getAcademicsReportData.
ClassReport computeClassReport(List<dynamic> students, List<dynamic> attendance, DateTime start, DateTime end, String standardName, {String langCode = 'en', String? classPrefix, String? notProvidedLabel}) {
  final s = _dateOnly(start);
  final e = _dateOnly(end);
  final schoolDaysCount = e.difference(s).inDays.abs() + 1;

  final inRange = attendance.where((r) {
    final d = DateTime.tryParse(r['date']?.toString() ?? '');
    if (d == null) return false;
    final dd = _dateOnly(d);
    return !dd.isBefore(s) && !dd.isAfter(e);
  }).toList();

  final rows = students.map((st) {
    final uid = st['user_id']?.toString() ?? '';
    final studentRecords = inRange.where((r) => r['student_id']?.toString() == uid).toList();
    final statusByDate = buildDayStatusMap(studentRecords);
    final present = statusByDate.values.where((v) => v == 'present').length;
    final absent = statusByDate.values.where((v) => v == 'absent').length;
    final noRecord = schoolDaysCount - (present + absent);
    // A day nobody marked attendance for is a holiday, not a day the
    // student missed — excluded from the rate rather than counted against
    // them. This also naturally excludes any day before the student had
    // attendance records at all (e.g. before they joined the class).
    final markedRate = (present + absent) > 0 ? roundToOneDecimal(present / (present + absent) * 100) : 0.0;
    final overallRate = markedRate;
    final phone = st['phone']?.toString();
    final clsVal = '${st['grade'] ?? ''}-${st['section'] ?? ''}';
    final clsLabel = classPrefix != null ? '$classPrefix $clsVal' : (langCode == 'gu' ? 'વર્ગ $clsVal' : 'Class $clsVal');
    return StudentReportRow(
      id: st['id']?.toString() ?? uid,
      userId: uid,
      name: st['full_name']?.toString() ?? '',
      classLabel: clsLabel,
      markedRate: markedRate,
      overallRate: overallRate,
      present: present,
      absent: absent,
      noRecord: noRecord,
      phone: (phone != null && phone.isNotEmpty) ? phone : (notProvidedLabel ?? (langCode == 'gu' ? 'પ્રદાન કરેલ નથી' : 'Not provided')),
      dateStatusMap: statusByDate,
    );
  }).toList();

  final totalPresentSum = rows.fold<int>(0, (sum, r) => sum + r.present);
  final overallRateAvg = rows.isNotEmpty ? roundToOneDecimal(rows.fold<double>(0, (sum, r) => sum + r.overallRate) / rows.length) : 0.0;
  final distribution = {
    'excellent': rows.where((r) => r.markedRate >= 90).length,
    'good': rows.where((r) => r.markedRate >= 75 && r.markedRate < 90).length,
    'attention': rows.where((r) => r.markedRate < 75).length,
  };

  return ClassReport(
    standardName: standardName,
    totalStudents: students.length,
    schoolDays: schoolDaysCount,
    totalPresent: totalPresentSum,
    overallRate: overallRateAvg,
    distribution: distribution,
    students: rows,
  );
}

// ---------------------------------------------------------------------------
// Test results (class-wide and individual)
// ---------------------------------------------------------------------------

class StudentTestRow {
  final String studentId;
  final String name;
  final double averagePercentage;
  final int testCount;
  const StudentTestRow({required this.studentId, required this.name, required this.averagePercentage, required this.testCount});
}

class TestResultsSummary {
  final int totalTests; // distinct test titles
  final int totalEntries; // total result rows across all students
  final double classAverage;
  final List<StudentTestRow> students;
  const TestResultsSummary({required this.totalTests, required this.totalEntries, required this.classAverage, required this.students});
}

TestResultsSummary computeTestResultsSummary(List<dynamic> results, List<dynamic> students) {
  final byStudent = <String, List<double>>{};
  final testTitles = <String>{};
  for (final r in results) {
    final uid = r['student_id']?.toString() ?? '';
    final pct = (r['percentage'] as num?)?.toDouble() ?? 0;
    byStudent.putIfAbsent(uid, () => []).add(pct);
    final title = r['test_title']?.toString();
    if (title != null && title.isNotEmpty) testTitles.add(title);
  }
  final rows = students.map((s) {
    final uid = s['user_id']?.toString() ?? '';
    final scores = byStudent[uid] ?? const <double>[];
    final avg = scores.isNotEmpty ? roundToOneDecimal(scores.reduce((a, b) => a + b) / scores.length) : 0.0;
    return StudentTestRow(studentId: uid, name: s['full_name']?.toString() ?? '', averagePercentage: avg, testCount: scores.length);
  }).toList();
  final allPercentages = results.map((r) => (r['percentage'] as num?)?.toDouble() ?? 0.0).toList();
  final classAvg = allPercentages.isNotEmpty ? roundToOneDecimal(allPercentages.reduce((a, b) => a + b) / allPercentages.length) : 0.0;
  return TestResultsSummary(totalTests: testTitles.length, totalEntries: results.length, classAverage: classAvg, students: rows);
}

class IndividualTestRow {
  final String testTitle;
  final String subject;
  final String testType;
  final double marksObtained;
  final double totalMarks;
  final double percentage;
  final String gradeLetter;
  final String testDate;
  const IndividualTestRow({
    required this.testTitle,
    required this.subject,
    required this.testType,
    required this.marksObtained,
    required this.totalMarks,
    required this.percentage,
    required this.gradeLetter,
    required this.testDate,
  });
}

List<IndividualTestRow> mapIndividualTestRows(List<dynamic> results) {
  final rows = results
      .map((r) => IndividualTestRow(
            testTitle: r['test_title']?.toString() ?? '',
            subject: r['subject']?.toString() ?? '',
            testType: r['test_type']?.toString() ?? '',
            marksObtained: (r['marks_obtained'] as num?)?.toDouble() ?? 0,
            totalMarks: (r['total_marks'] as num?)?.toDouble() ?? 0,
            percentage: (r['percentage'] as num?)?.toDouble() ?? 0,
            gradeLetter: r['grade_letter']?.toString() ?? '',
            testDate: r['test_date']?.toString() ?? '',
          ))
      .toList();
  rows.sort((a, b) => b.testDate.compareTo(a.testDate));
  return rows;
}

double averagePercentage(List<IndividualTestRow> rows) {
  if (rows.isEmpty) return 0.0;
  return roundToOneDecimal(rows.map((r) => r.percentage).reduce((a, b) => a + b) / rows.length);
}

// ---------------------------------------------------------------------------
// CSV export content builders (fed into export_utils.dart's real
// PDF/CSV file export — these just build the text/table content).
// ---------------------------------------------------------------------------

String buildClassReportCsv(ClassReport r, DateTime start, DateTime end, String className, {TestResultsSummary? testResults, String subjectLabel = '', String langCode = 'en'}) {
  final isGu = langCode == 'gu';
  final b = StringBuffer();
  b.writeln(isGu
      ? '$className માટે હાજરી અહેવાલ${subjectLabel.isNotEmpty ? ' — $subjectLabel' : ''}'
      : 'Attendance Report for $className${subjectLabel.isNotEmpty ? ' — $subjectLabel' : ''}');
  b.writeln(isGu ? 'સમયગાળો: ${isoDate(start)} થી ${isoDate(end)}' : 'Period: ${isoDate(start)} to ${isoDate(end)}');
  b.writeln(isGu ? 'કુલ વિદ્યાર્થીઓ: ${r.totalStudents}' : 'Total Students: ${r.totalStudents}');
  b.writeln(isGu ? 'શાળાના દિવસો: ${r.schoolDays}' : 'School Days: ${r.schoolDays}');
  b.writeln(isGu ? 'કુલ વર્ગ હાજરી દર: ${r.overallRate}%' : 'Overall Class Attendance Rate: ${r.overallRate}%');
  b.writeln('');
  b.writeln(isGu ? 'વિદ્યાર્થીનું નામ,વર્ગ,હાજર દિવસો,ગેરહાજર દિવસો,હાજરી દર' : 'Student Name,Role,Present Days,Absent Days,Attendance Rate');
  for (final s in r.students) {
    b.writeln('"${s.name}","${s.classLabel}",${s.present},${s.absent},${s.markedRate}%');
  }
  if (testResults != null) {
    b.writeln('');
    b.writeln(isGu
        ? 'કસોટી પરિણામો${subjectLabel.isNotEmpty ? ' — $subjectLabel' : ''}'
        : 'Test Results${subjectLabel.isNotEmpty ? ' — $subjectLabel' : ''}');
    b.writeln(isGu ? 'નોંધાયેલ કસોટીઓ: ${testResults.totalTests}' : 'Tests Recorded: ${testResults.totalTests}');
    b.writeln(isGu ? 'વર્ગ સરેરાશ ગુણ: ${testResults.classAverage}%' : 'Class Average Score: ${testResults.classAverage}%');
    b.writeln('');
    b.writeln(isGu ? 'વિદ્યાર્થીનું નામ,લેવાયેલી કસોટીઓ,સરેરાશ ગુણ' : 'Student Name,Tests Taken,Average Score');
    for (final s in testResults.students) {
      b.writeln('"${s.name}",${s.testCount},${s.averagePercentage}%');
    }
  }
  return b.toString();
}

String buildIndividualReportCsv({
  required String name,
  required String phone,
  required ReportStats stats,
  required DateTime start,
  required DateTime end,
  required List<MonthBreakdown> breakdown,
  List<IndividualTestRow>? testRows,
  String langCode = 'en',
}) {
  final isGu = langCode == 'gu';
  final b = StringBuffer();
  b.writeln(isGu ? '$name માટે વ્યક્તિગત હાજરી અહેવાલ' : 'Individual Attendance Report for $name');
  b.writeln(isGu ? 'સંપર્ક: $phone' : 'Contact: $phone');
  b.writeln(isGu ? 'સમયગાળો: ${isoDate(start)} થી ${isoDate(end)}' : 'Period: ${isoDate(start)} to ${isoDate(end)}');
  b.writeln(isGu ? 'કુલ દિવસો: ${stats.schoolDays}' : 'Total Days: ${stats.schoolDays}');
  b.writeln(isGu ? 'હાજર દિવસો: ${stats.present}' : 'Present Days: ${stats.present}');
  b.writeln(isGu ? 'ગેરહાજર દિવસો: ${stats.absent}' : 'Absent Days: ${stats.absent}');
  b.writeln(isGu ? 'હાજરી દર: ${stats.rate}%' : 'Attendance Rate: ${stats.rate}%');
  b.writeln('');
  b.writeln(isGu ? 'માસિક વિભાજન' : 'Monthly Breakdown');
  b.writeln(isGu ? 'મહિનો,કુલ દિવસો,હાજર,ગેરહાજર,દર' : 'Month,Total Days,Present,Absent,Rate');
  for (final m in breakdown) {
    b.writeln('"${m.monthName}",${m.totalDays},${m.present},${m.absent},${m.rate}%');
  }
  b.writeln('');
  b.writeln(isGu ? 'દૈનિક હાજરી રેકોર્ડ' : 'Daily Attendance Records');
  b.writeln(isGu ? 'તારીખ,સ્થિતિ' : 'Date,Status');
  var cur = _dateOnly(start);
  final e = _dateOnly(end);
  while (!cur.isAfter(e)) {
    final key = isoDate(cur);
    final rawStatus = stats.dateStatusMap[key] ?? 'norecord';
    final status = isGu
        ? (rawStatus == 'present'
            ? 'હાજર'
            : rawStatus == 'absent'
                ? 'ગેરહાજર'
                : 'નોંધ નથી')
        : rawStatus;
    b.writeln('"$key","$status"');
    cur = cur.add(const Duration(days: 1));
  }
  if (testRows != null) {
    b.writeln('');
    b.writeln(isGu ? 'કસોટી પરિણામો' : 'Test Results');
    if (testRows.isEmpty) {
      b.writeln(isGu
          ? 'આ વિષય/સમયગાળામાં આ વિદ્યાર્થી માટે કોઈ કસોટી પરિણામ નોંધાયેલ નથી.'
          : 'No test results recorded for this student in this subject/period.');
    } else {
      b.writeln(isGu ? 'સરેરાશ ગુણ: ${averagePercentage(testRows)}%' : 'Average Score: ${averagePercentage(testRows)}%');
      b.writeln('');
      b.writeln(isGu
          ? 'કસોટીનું નામ,વિષય,પ્રકાર,મેળવેલ ગુણ,કુલ ગુણ,ટકાવારી,ગ્રેડ,તારીખ'
          : 'Test Title,Subject,Type,Marks Obtained,Total Marks,Percentage,Grade,Date');
      for (final t in testRows) {
        b.writeln('"${t.testTitle}","${t.subject}","${t.testType}",${t.marksObtained},${t.totalMarks},${t.percentage}%,"${t.gradeLetter}","${t.testDate}"');
      }
    }
  }
  return b.toString();
}

String buildTextReport({
  required String title,
  required String subtitle,
  required ReportStats stats,
  required List<MonthBreakdown> breakdown,
  String langCode = 'en',
}) {
  final isGu = langCode == 'gu';
  final b = StringBuffer();
  b.writeln(title);
  b.writeln(subtitle);
  b.writeln('-' * 36);
  b.writeln(isGu ? 'કુલ દિવસો: ${stats.schoolDays}' : 'Total Days: ${stats.schoolDays}');
  b.writeln(isGu ? 'હાજર દિવસો: ${stats.present}' : 'Present Days: ${stats.present}');
  b.writeln(isGu ? 'ગેરહાજર દિવસો: ${stats.absent}' : 'Absent Days: ${stats.absent}');
  b.writeln(isGu ? 'હાજરી દર: ${stats.rate}%' : 'Attendance Rate: ${stats.rate}%');
  b.writeln('');
  b.writeln(isGu ? 'માસિક વિભાજન:' : 'Monthly Breakdown:');
  for (final m in breakdown) {
    b.writeln(isGu
        ? '  ${m.monthName}: ${m.present}/${m.totalDays} હાજર (${m.rate}%)'
        : '  ${m.monthName}: ${m.present}/${m.totalDays} present (${m.rate}%)');
  }
  return b.toString();
}

Future<void> copyReportToClipboard(BuildContext context, String content, {String? message}) async {
  final effectiveMessage = message ??
      Localizations.of<AppLocalizations>(context, AppLocalizations)?.reportCopiedClipboard ??
      'Report copied — paste into a spreadsheet or notes app.';
  await Clipboard.setData(ClipboardData(text: content));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(effectiveMessage)));
  }
}
