import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/simple_bar_chart.dart';
import '../../widgets/trend_line_chart.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _scope = 'overall'; // overall | class
  String _classId = '';
  List<String> _classOptions = [];
  bool _loadingAnalytics = true;
  Map<String, dynamic>? _analytics;

  List<dynamic> _results = [];
  bool _loadingResults = false;
  String _resultsSearch = '';
  List<dynamic> _todayClassAttendance = [];
  String _todayDate = '';

  @override
  void initState() {
    super.initState();
    _loadClassOptions();
    _fetchAnalytics();
    _fetchResults();
    _fetchBreakdown();
  }

  Future<void> _fetchBreakdown({bool forceRefresh = false}) async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.getCached(
        '/admin/reports/breakdown',
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) {
            setState(() {
              _todayClassAttendance = (cached['today_class_attendance'] as List?) ?? [];
              _todayDate = cached['today_date']?.toString() ?? '';
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data is Map) {
          setState(() {
            _todayClassAttendance = (data['today_class_attendance'] as List?) ?? [];
            _todayDate = data['today_date']?.toString() ?? '';
          });
        }
      }
    } catch (e) {
      print('Failed to load today class attendance breakdown: $e');
    }
  }

  Future<void> _loadClassOptions({bool forceRefresh = false}) async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.getCached(
        '/classes',
        freshFor: const Duration(minutes: 2),
        forceRefresh: forceRefresh,
      );
      if (res.statusCode == 200 && mounted) {
        final List data = jsonDecode(res.body);
        setState(() {
          _classOptions = data.map((c) => '${c['grade']}-${c['section']}'.toString()).toList();
          if (_classId.isEmpty && _classOptions.isNotEmpty) _classId = _classOptions.first;
        });
      }
    } catch (e) {
      print('Failed to load classes for report scope filter: $e');
    }
  }

  Future<void> _fetchAnalytics({bool forceRefresh = false}) async {
    if (forceRefresh || _analytics == null) {
      setState(() => _loadingAnalytics = true);
    }
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final params = <String, String>{'type': _scope};
      if (_scope == 'class' && _classId.isNotEmpty) params['class_id'] = _classId;
      final res = await api.getCached(
        '/admin/analytics',
        params: params,
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) {
            setState(() {
              _analytics = Map<String, dynamic>.from(cached);
              _loadingAnalytics = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _analytics = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load report analytics: $e');
    }
    if (mounted) setState(() => _loadingAnalytics = false);
  }

  Future<void> _fetchResults({bool forceRefresh = false}) async {
    if (forceRefresh || _results.isEmpty) {
      setState(() => _loadingResults = true);
    }
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final params = <String, String>{};
      if (_scope == 'class' && _classId.isNotEmpty) {
        final parts = _classId.split('-');
        params['grade'] = parts[0];
        params['section'] = parts.length > 1 ? parts[1] : '';
      }
      final res = await api.getCached(
        '/results',
        params: params,
        freshFor: const Duration(seconds: 90),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _results = cached;
              _loadingResults = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _results = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load results: $e');
    }
    if (mounted) setState(() => _loadingResults = false);
  }

  void _refreshAll({bool forceRefresh = false}) {
    _fetchAnalytics(forceRefresh: forceRefresh);
    _fetchResults(forceRefresh: forceRefresh);
    _fetchBreakdown(forceRefresh: forceRefresh);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = _analytics;
    final List subjectPerformance = a?['subject_performance'] ?? [];
    final List attendanceTrend = a?['attendance_trend'] ?? [];
    final List gradeTrend = a?['grade_trend'] ?? [];
    final List highPerformers = a?['high_performers'] ?? [];
    final List attendanceWarnings = a?['attendance_warnings'] ?? [];

    final filteredResults = _results.where((r) {
      final q = _resultsSearch.toLowerCase();
      return q.isEmpty ||
          (r['student_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (r['test_title']?.toString().toLowerCase().contains(q) ?? false) ||
          (r['subject']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.adminReportsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppConstants.primary), onPressed: () => _refreshAll(forceRefresh: true)),
          const LanguageToggle(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _fetchAnalytics(forceRefresh: true),
            _fetchResults(forceRefresh: true),
            _fetchBreakdown(forceRefresh: true),
          ]);
        },
        color: AppConstants.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          children: [
            // Scope filter
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
              child: Row(
                children: [
                  _scopeTab('overall', l10n.adminDashScopeOverall),
                  _scopeTab('class', l10n.adminDashScopeClass),
                ],
              ),
            ),
            if (_scope == 'class') ...[
              const SizedBox(height: 8),
              if (_classOptions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4))),
                  child: Text(l10n.adminReportsNoClassesYet, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4))),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _classOptions.contains(_classId) ? _classId : _classOptions.first,
                      isExpanded: true,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                      items: _classOptions.map((c) => DropdownMenuItem(value: c, child: Text(l10n.studyMaterialClassLabel(c), overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
                      onChanged: (v) {
                        setState(() => _classId = v ?? _classId);
                        _refreshAll();
                      },
                    ),
                  ),
                ),
            ],
            const SizedBox(height: AppConstants.spaceLg),

            if (_loadingAnalytics)
              const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
            else ...[
              if (_todayClassAttendance.isNotEmpty) ...[
                _card(
                  _todayDate.isNotEmpty ? "Today's Attendance ($_todayDate)" : "Today's Attendance",
                  Table(
                    columnWidths: const {
                      0: FlexColumnWidth(1.5),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                      3: FlexColumnWidth(1.2),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      TableRow(
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.35))),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('Class', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('Present', textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('Absent', textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('Rate', textAlign: TextAlign.right, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                          ),
                        ],
                      ),
                      ..._todayClassAttendance.map((row) {
                        final isMarked = row['is_marked'] == true;
                        final present = row['present_count'] ?? 0;
                        final absent = row['absent_count'] ?? 0;
                        final rate = row['attendance_rate'] ?? 0;
                        return TableRow(
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: AppConstants.outlineVariant.withOpacity(0.15))),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text('Class ${row['class_key'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text('$present', textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppConstants.emerald))),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text('$absent', textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppConstants.error))),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text(
                                isMarked ? '$rate%' : 'Not Marked',
                                textAlign: TextAlign.right,
                                style: GoogleFonts.inter(
                                  textStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isMarked ? AppConstants.primary : AppConstants.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceMd),
              ],
              _card(
                l10n.adminDashSubjectPerformance,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: subjectPerformance.map<Widget>((subj) {
                    final score = (subj['score'] as num).toDouble();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(subj['name'].toString(), style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                              Text('${score.toStringAsFixed(0)}%', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConstants.primary))),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: (score / 100).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: AppConstants.outlineVariant.withOpacity(0.3),
                              valueColor: const AlwaysStoppedAnimation<Color>(AppConstants.primary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              _card(
                l10n.adminDashAttendanceTrend,
                SimpleBarChart(
                  height: 130,
                  barColor: AppConstants.primary,
                  highlightIndex: attendanceTrend.length - 1,
                  points: attendanceTrend.map<BarChartPoint>((e) => BarChartPoint(e['month'].toString(), (e['rate'] as num).toDouble())).toList(),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              _card(
                l10n.adminDashAcademicGradeTrend,
                TrendLineChart(
                  height: 110,
                  xLabels: gradeTrend.map((e) => e['label'].toString()).toList().cast<String>(),
                  series: [
                    TrendSeries(label: l10n.adminDashScoreLabel, color: AppConstants.secondary, values: gradeTrend.map((e) => (e['score'] as num).toDouble()).toList()),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              if (highPerformers.isNotEmpty)
                _card(
                  l10n.adminDashHighPerformers,
                  Column(
                    children: highPerformers.map<Widget>((p) => _spotlightRow(p['initials']?.toString() ?? '?', p['name']?.toString() ?? '', '${p['grade'] ?? ''} • ${p['section'] ?? ''}', p['gpa']?.toString() ?? '', AppConstants.emerald)).toList(),
                  ),
                ),
              if (highPerformers.isNotEmpty) const SizedBox(height: AppConstants.spaceMd),
              if (attendanceWarnings.isNotEmpty)
                _card(
                  l10n.adminDashAttendanceAlerts,
                  Column(
                    children: attendanceWarnings.map<Widget>((w) => _spotlightRow(w['initials']?.toString() ?? '?', w['name']?.toString() ?? '', '${w['grade'] ?? ''} • ${w['section'] ?? ''}', w['rate']?.toString() ?? '', AppConstants.error)).toList(),
                  ),
                ),
              const SizedBox(height: AppConstants.spaceLg),
            ],

            // Results browser
            Text(l10n.adminReportsTestScoreRecords, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
            const SizedBox(height: AppConstants.spaceSm),
            TextField(
              onChanged: (v) => setState(() => _resultsSearch = v),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: l10n.adminReportsSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20, color: AppConstants.outline),
                filled: true,
                fillColor: AppConstants.surfaceContainerLowest,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusFull), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            if (_loadingResults)
              const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
            else if (filteredResults.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg)),
                child: Text(l10n.adminReportsNoTestScoresFound, textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              )
            else
              ...filteredResults.take(50).map((r) {
                final pct = (r['percentage'] as num?)?.toDouble() ?? 0;
                final gradeLetter = r['grade_letter']?.toString() ?? '';
                final color = gradeLetter == 'F' ? AppConstants.error : (gradeLetter == 'A+' || gradeLetter == 'A' ? AppConstants.emerald : AppConstants.primary);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r['student_name']?.toString() ?? l10n.studentDashStudentFallback, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                            Text('${r['test_title'] ?? ''} • ${r['subject'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text('${pct.toStringAsFixed(0)}% • $gradeLetter', style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: color))),
                      ),
                    ],
                  ),
                );
              }),
            if (filteredResults.length > 50)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(l10n.adminReportsShowingOf(filteredResults.length), textAlign: TextAlign.center, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.outline))),
              ),
          ],
        ),
      ),
    );
  }

  Widget _scopeTab(String value, String label) {
    final isActive = _scope == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _scope = value);
          _refreshAll();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(color: isActive ? AppConstants.primary : Colors.transparent, borderRadius: BorderRadius.circular(11)),
          alignment: Alignment.center,
          child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant))),
        ),
      ),
    );
  }

  Widget _card(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
          const SizedBox(height: AppConstants.spaceMd),
          child,
        ],
      ),
    );
  }

  Widget _spotlightRow(String initials, String name, String subtitle, String value, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
      child: Row(
        children: [
          CircleAvatar(radius: 16, backgroundColor: color.withOpacity(0.12), child: Text(initials, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color))),
          const SizedBox(width: AppConstants.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                Text(subtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
              ],
            ),
          ),
          Text(value, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))),
        ],
      ),
    );
  }
}
