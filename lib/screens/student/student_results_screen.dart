import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/trend_line_chart.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/report_widgets.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class StudentResultsScreen extends StatefulWidget {
  const StudentResultsScreen({Key? key}) : super(key: key);

  @override
  State<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends State<StudentResultsScreen> {
  bool _isLoading = true;
  List<dynamic> _results = [];
  int _testLimit = 5;

  // Mirrors AcademicsHub.jsx's Grades & Results tab: Subject + Timeframe,
  // both re-fetched from the server on change (same params the backend
  // already accepts) — the existing Last 5/10/All chips stay as a further
  // client-side refinement on top of the server-filtered set.
  String _subject = 'All';
  String _dateRangePreset = 'all'; // all | 30days | semester | custom
  DateTime? _customStart;
  DateTime? _customEnd;

  List<List<String>> _dateRangeOptions(AppLocalizations l10n) => [
        ['all', l10n.resultsRangeAllTime],
        ['30days', l10n.resultsRangeLast30],
        ['semester', l10n.resultsRangeSemester],
        ['custom', l10n.resultsRangeCustom],
      ];

  @override
  void initState() {
    super.initState();
    _fetchResults();
  }

  Map<String, String> _dateRangeParams() {
    if (_dateRangePreset == 'custom') {
      if (_customStart == null || _customEnd == null) return {};
      return {'start_date': _isoDate(_customStart!), 'end_date': _isoDate(_customEnd!)};
    }
    if (_dateRangePreset == '30days') {
      final end = DateTime.now();
      final start = end.subtract(const Duration(days: 30));
      return {'start_date': _isoDate(start), 'end_date': _isoDate(end)};
    }
    if (_dateRangePreset == 'semester') {
      final now = DateTime.now();
      return {'start_date': _isoDate(DateTime(now.year, 6, 1)), 'end_date': _isoDate(DateTime(now.year, 12, 31))};
    }
    return {};
  }

  String _isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _fetchResults({bool forceRefresh = false}) async {
    if (forceRefresh || _results.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final params = {'student_id': user.id, ..._dateRangeParams()};
      if (_subject != 'All') params['subject'] = _subject;
      final res = await apiService.getCached(
        '/results',
        params: params,
        freshFor: const Duration(seconds: 90),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _results = cached;
              _isLoading = false;
            });
          }
        },
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _results = jsonDecode(res.body));
      }
    } catch (e) {
      print('Failed to load student results: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = Provider.of<AuthProvider>(context).user;
    final subjectOptions = (user?.subjects as List?)?.map((s) => s.toString()).toList() ?? <String>[];

    final totalTests = _results.length;
    final avgMarks = totalTests > 0 ? (_results.fold<double>(0, (s, r) => s + (r['percentage'] as num)) / totalTests).round() : 0;
    final highestScore = totalTests > 0 ? _results.map((r) => (r['percentage'] as num)).reduce((a, b) => a > b ? a : b) : 0;
    final rank = avgMarks >= 90 ? '#1' : (avgMarks >= 80 ? '#2' : '#3');
    final rankPercentile = avgMarks >= 90 ? l10n.resultsTopPercentOfClass('0.5') : (avgMarks >= 80 ? l10n.resultsTopPercentOfClass('1') : l10n.resultsTopPercentOfClass('5'));

    final sorted = List<dynamic>.from(_results)
      ..sort((a, b) => (b['test_date']?.toString() ?? b['created_at']?.toString() ?? '').compareTo(a['test_date']?.toString() ?? a['created_at']?.toString() ?? ''));
    final visible = sorted.take(_testLimit).toList();

    final trendValues = visible.reversed.map((r) => (r['percentage'] as num).toDouble()).toList();
    final trendLabels = visible.reversed.map((r) => r['test_title']?.toString() ?? '').toList();

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.resultsPerformanceTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : RefreshIndicator(
              onRefresh: () => _fetchResults(forceRefresh: true),
              color: AppConstants.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile card
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spaceLg),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusXl), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: AppConstants.primary.withOpacity(0.1),
                            backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                            child: user?.avatar == null ? Text(user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'S', style: const TextStyle(color: AppConstants.primary, fontSize: 24, fontWeight: FontWeight.bold)) : null,
                          ),
                          const SizedBox(height: AppConstants.spaceSm),
                          Text(user?.fullName ?? l10n.studentDashStudentFallback, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            children: [
                              _pill(l10n.resultsRollLabel(user?.rollNumber ?? '-')),
                              _pill(l10n.resultsGradeLabel(user?.grade?.toString() ?? '-', user?.section?.toString() ?? '-')),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spaceMd),
                          const Divider(height: 1),
                          const SizedBox(height: AppConstants.spaceSm),
                          Row(
                            children: [
                              Expanded(child: _miniStat(l10n.resultsCurrentRank, rank)),
                              Expanded(child: _miniStat(l10n.resultsAvgMarks, '$avgMarks%')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceLg),

                    // Subject + timeframe filters
                    if (subjectOptions.isNotEmpty) ...[
                      SubjectFilter(
                        subjects: subjectOptions,
                        selected: _subject,
                        onChanged: (v) {
                          setState(() => _subject = v);
                          _fetchResults();
                        },
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                    ],
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(l10n.resultsTimeframeLabel, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.outline, letterSpacing: 0.3))),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.6))),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _dateRangePreset,
                          isExpanded: true,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                          items: _dateRangeOptions(l10n).map((o) => DropdownMenuItem(value: o[0], child: Text(o[1]))).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _dateRangePreset = v);
                            if (v != 'custom') _fetchResults();
                          },
                        ),
                      ),
                    ),
                    if (_dateRangePreset == 'custom') ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final picked = await showDatePicker(context: context, initialDate: _customStart ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
                                if (picked != null) {
                                  setState(() => _customStart = picked);
                                  _fetchResults();
                                }
                              },
                              child: Text(_customStart != null ? '${_customStart!.day}/${_customStart!.month}/${_customStart!.year}' : l10n.resultsFrom, style: const TextStyle(fontSize: 11)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final picked = await showDatePicker(context: context, initialDate: _customEnd ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
                                if (picked != null) {
                                  setState(() => _customEnd = picked);
                                  _fetchResults();
                                }
                              },
                              child: Text(_customEnd != null ? '${_customEnd!.day}/${_customEnd!.month}/${_customEnd!.year}' : l10n.resultsTo, style: const TextStyle(fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppConstants.spaceMd),

                    // Filter chips
                    Row(
                      children: [
                        _filterChip(l10n.resultsLast5, 5),
                        const SizedBox(width: 8),
                        _filterChip(l10n.resultsLast10, 10),
                        const SizedBox(width: 8),
                        _filterChip(l10n.resultsAll, 1000),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Summary cards
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppConstants.spaceSm,
                      crossAxisSpacing: AppConstants.spaceSm,
                      childAspectRatio: 1.6,
                      children: [
                        _summaryCard(Icons.analytics, l10n.resultsAvgMarks, '$avgMarks%'),
                        _summaryCard(Icons.military_tech, l10n.resultsHighest, '$highestScore%'),
                        _summaryCard(Icons.leaderboard, l10n.resultsRankLabel, '$rank • $rankPercentile'),
                        _summaryCard(Icons.history_edu, l10n.resultsTotalTests, '$totalTests'),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceLg),

                    if (trendValues.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(l10n.resultsMarksTrend, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                            const SizedBox(height: AppConstants.spaceMd),
                            TrendLineChart(
                              height: 130,
                              xLabels: trendLabels.length > 6 ? [trendLabels.first, trendLabels.last] : trendLabels,
                              series: [TrendSeries(label: l10n.resultsYou, color: AppConstants.primary, values: trendValues)],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                    ],

                    Text(l10n.resultsRecentPerformance, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    const SizedBox(height: AppConstants.spaceSm),
                    if (visible.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spaceLg),
                        decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusLg), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
                        child: Center(child: Text(l10n.resultsNoRecordsYet, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant))),
                      )
                    else
                      ...visible.map((r) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(AppConstants.spaceMd),
                            decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25))),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(r['test_title']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                      Text('${r['subject'] ?? ''} • ${r['test_date'] ?? r['created_at'] ?? ''}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${r['marks_obtained']}/${r['total_marks']}', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                                    Container(
                                      margin: const EdgeInsets.only(top: 2),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                      child: Text(r['grade_letter']?.toString() ?? '', style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppConstants.primary))),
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

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
        const SizedBox(height: 2),
        Text(value, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppConstants.primary))),
      ],
    );
  }

  Widget _filterChip(String label, int limit) {
    final isActive = _testLimit == limit;
    return GestureDetector(
      onTap: () => setState(() => _testLimit = limit),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppConstants.primary : AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: isActive ? null : Border.all(color: AppConstants.outlineVariant.withOpacity(0.5)),
        ),
        child: Text(label, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant))),
      ),
    );
  }

  Widget _summaryCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceSm),
      decoration: BoxDecoration(color: AppConstants.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppConstants.radiusMd), border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppConstants.primary, size: 18),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppConstants.onSurfaceVariant))),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
        ],
      ),
    );
  }
}
