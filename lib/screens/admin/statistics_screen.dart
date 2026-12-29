import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

// Admin "Statistics": figures and tables only (no charts), filterable by
// overall / class / subject and by last 7 days / month / custom dates.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;
int _i(dynamic v) => (v as num?)?.toInt() ?? 0;
String _pct(dynamic v) => '${_d(v).toStringAsFixed(_d(v) == _d(v).roundToDouble() ? 0 : 1)}%';

class _StatisticsScreenState extends State<StatisticsScreen> {
  static final _iso = DateFormat('yyyy-MM-dd');

  String _scope = 'overall'; // overall | class | subject
  String? _classKey;
  String? _subject;
  String _period = 'month'; // week | last_week | month | last_month | quarter | custom
  String _quarter = 'Q3';
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime? _from;
  DateTime? _to;

  List<String> _classes = [];
  List<String> _subjects = [];
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _quarter = 'Q${((DateTime.now().month - 1) ~/ 3) + 1}';
    _loadOptions();
    _load();
  }

  Future<void> _loadOptions() async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/admin/statistics/options');
      if (res.statusCode == 200 && mounted) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _classes = ((body['classes'] as List?) ?? []).map((e) => e.toString()).toList();
          _subjects = ((body['subjects'] as List?) ?? []).map((e) => e.toString()).toList();
        });
      }
    } catch (_) {}
  }

  Map<String, String>? _params() {
    final p = <String, String>{'scope': _scope, 'period': _period};
    if (_scope == 'class') {
      if (_classKey == null) return null;
      p['class'] = _classKey!;
    }
    if (_scope == 'subject') {
      if (_subject == null) return null;
      p['subject'] = _subject!;
      if (_classKey != null) p['class'] = _classKey!;
    }
    if (_period == 'month') p['month'] = DateFormat('yyyy-MM').format(_month);
    if (_period == 'quarter') {
      p['quarter'] = _quarter;
      p['year'] = '${_month.year}';
    }
    if (_period == 'custom') {
      if (_from == null || _to == null) return null;
      p['from'] = _iso.format(_from!);
      p['to'] = _iso.format(_to!);
    }
    return p;
  }

  Future<void> _load() async {
    final params = _params();
    if (params == null) {
      setState(() {
        _data = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.get('/admin/statistics', params: params);
      if (!mounted || id != _requestId) return;
      if (res.statusCode == 200) {
        setState(() {
          _data = jsonDecode(res.body) as Map<String, dynamic>;
          _loading = false;
        });
        return;
      }
      String msg = AppLocalizations.of(context).statsLoadFailed;
      try {
        msg = (jsonDecode(res.body)['detail'] ?? msg).toString();
      } catch (_) {}
      setState(() {
        _error = msg;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = AppLocalizations.of(context).statsLoadFailed;
        _loading = false;
      });
    }
  }

  void _setScope(String scope) {
    setState(() {
      _scope = scope;
      if (scope == 'class') _classKey ??= _classes.isNotEmpty ? _classes.first : null;
      if (scope == 'subject') _subject ??= _subjects.isNotEmpty ? _subjects.first : null;
      if (scope == 'overall') {
        _classKey = null;
        _subject = null;
      }
    });
    _load();
  }

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
    });
    _load();
  }

  // ---- small UI pieces -------------------------------------------------------------------
  TextStyle _t(double size, {FontWeight w = FontWeight.w600, Color? color}) =>
      GoogleFonts.inter(textStyle: TextStyle(fontSize: size, fontWeight: w, color: color ?? AppConstants.onSurface));

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
        ),
        child: child,
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: _t(13, w: FontWeight.w800)),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          selectedColor: AppConstants.primary,
          labelStyle: _t(11.5, w: FontWeight.bold, color: selected ? Colors.white : AppConstants.onSurfaceVariant),
          onSelected: (_) => onTap(),
        ),
      );

  Widget _dropdown(String label, String? value, List<String> items, ValueChanged<String?> onChanged, {String? allLabel}) {
    return DropdownButtonFormField<String?>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        if (allLabel != null) DropdownMenuItem<String?>(value: null, child: Text(allLabel)),
        ...items.map((e) => DropdownMenuItem<String?>(value: e, child: Text(e, overflow: TextOverflow.ellipsis))),
      ],
      onChanged: onChanged,
    );
  }

  Widget _kpi(String label, String value) => Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: _t(24, w: FontWeight.w900, color: AppConstants.primary)),
            const SizedBox(height: 2),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: _t(11, w: FontWeight.w700, color: AppConstants.onSurfaceVariant)),
          ],
        ),
      );

  Widget _kv(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: _t(12, color: AppConstants.onSurfaceVariant))),
            Text(value, style: _t(13, w: bold ? FontWeight.w900 : FontWeight.w800)),
          ],
        ),
      );

  // Compact table: first column is text, the rest are right-aligned figures.
  Widget _table(List<String> headers, List<List<String>> rows) {
    TableRow row(List<String> cells, {bool head = false}) => TableRow(
          decoration: head ? BoxDecoration(color: AppConstants.surfaceContainerLow) : null,
          children: [
            for (int c = 0; c < cells.length; c++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                child: Text(
                  cells[c],
                  textAlign: c == 0 ? TextAlign.left : TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(head ? 10.5 : 11.5, w: head ? FontWeight.w800 : FontWeight.w600, color: head ? AppConstants.onSurfaceVariant : AppConstants.onSurface),
                ),
              ),
          ],
        );
    return Table(
      columnWidths: {0: const FlexColumnWidth(2.2), for (int c = 1; c < headers.length; c++) c: const FlexColumnWidth(1.1)},
      children: [row(headers, head: true), ...rows.map(row)],
    );
  }

  Widget _personList(List<dynamic> items, String Function(Map) trailing, String Function(Map) subtitle) {
    return Column(
      children: items.cast<Map>().map((p) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['name']?.toString() ?? '', style: _t(12.5, w: FontWeight.w800)),
                    Text(subtitle(p), style: _t(10.5, color: AppConstants.onSurfaceVariant)),
                  ],
                ),
              ),
              Text(trailing(p), style: _t(13, w: FontWeight.w900, color: AppConstants.primary)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _filters(AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.yMMMd(locale);
    final now = DateTime.now();
    final canGoNext = _month.isBefore(DateTime(now.year, now.month, 1));
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _chip(l10n.statsScopeOverall, _scope == 'overall', () => _setScope('overall')),
              _chip(l10n.statsScopeClass, _scope == 'class', () => _setScope('class')),
              _chip(l10n.statsScopeSubject, _scope == 'subject', () => _setScope('subject')),
            ]),
          ),
          if (_scope == 'class') ...[
            const SizedBox(height: 10),
            _dropdown(l10n.statsClassLabel, _classKey, _classes, (v) {
              setState(() => _classKey = v);
              _load();
            }),
          ],
          if (_scope == 'subject') ...[
            const SizedBox(height: 10),
            _dropdown(l10n.statsSubjectLabel, _subject, _subjects, (v) {
              setState(() => _subject = v);
              _load();
            }),
            const SizedBox(height: 10),
            _dropdown(l10n.statsClassLabel, _classKey, _classes, (v) {
              setState(() => _classKey = v);
              _load();
            }, allLabel: l10n.statsAllClasses),
          ],
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _chip(l10n.statsPeriodWeek, _period == 'week', () {
                setState(() => _period = 'week');
                _load();
              }),
              _chip(l10n.statsPeriodLastWeek, _period == 'last_week', () {
                setState(() => _period = 'last_week');
                _load();
              }),
              _chip(l10n.statsPeriodMonth, _period == 'month', () {
                setState(() => _period = 'month');
                _load();
              }),
              _chip(l10n.statsPeriodLastMonth, _period == 'last_month', () {
                setState(() => _period = 'last_month');
                _load();
              }),
              _chip(l10n.statsPeriodQuarter, _period == 'quarter', () {
                setState(() => _period = 'quarter');
                _load();
              }),
              _chip(l10n.statsPeriodCustom, _period == 'custom', () {
                setState(() {
                  _period = 'custom';
                  _from ??= now.subtract(const Duration(days: 29));
                  _to ??= now;
                });
                _load();
              }),
            ]),
          ),
          if (_period == 'quarter') ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Q1', 'Q2', 'Q3', 'Q4'].map((q) {
                  final isSel = _quarter == q;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(q),
                      selected: isSel,
                      selectedColor: AppConstants.primary,
                      labelStyle: _t(11.5, w: FontWeight.bold, color: isSel ? Colors.white : AppConstants.onSurfaceVariant),
                      onSelected: (_) {
                        setState(() => _quarter = q);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          if (_period == 'month') ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() => _month = DateTime(_month.year, _month.month - 1, 1));
                    _load();
                  },
                ),
                Text(DateFormat.yMMMM(locale).format(_month), style: _t(13, w: FontWeight.w800)),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: canGoNext
                      ? () {
                          setState(() => _month = DateTime(_month.year, _month.month + 1, 1));
                          _load();
                        }
                      : null,
                ),
              ],
            ),
          ],
          if (_period == 'custom') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text('${l10n.statsFrom}: ${_from == null ? l10n.statsPickDate : fmt.format(_from!)}', overflow: TextOverflow.ellipsis, style: _t(11.5, w: FontWeight.w700, color: AppConstants.primary)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text('${l10n.statsTo}: ${_to == null ? l10n.statsPickDate : fmt.format(_to!)}', overflow: TextOverflow.ellipsis, style: _t(11.5, w: FontWeight.w700, color: AppConstants.primary)),
                  ),
                ),
              ],
            ),
          ],
          if (_data != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.statsRange(fmt.format(DateTime.parse(_data!['from'].toString())), fmt.format(DateTime.parse(_data!['to'].toString()))),
              style: _t(10.5, color: AppConstants.outline),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _results(AppLocalizations l10n) {
    final d = _data!;
    final att = (d['attendance'] as Map).cast<String, dynamic>();
    final perf = (d['performance'] as Map).cast<String, dynamic>();
    final dist = (perf['grade_distribution'] as Map?)?.cast<String, dynamic>() ?? {};
    final byClass = ((d['by_class'] as List?) ?? []).cast<Map>();
    final bySubject = ((d['by_subject'] as List?) ?? []).cast<Map>();
    final timeline = ((d['timeline'] as List?) ?? []).cast<Map>();
    final top = (d['top_performers'] as List?) ?? [];
    final needs = (d['needs_attention'] as List?) ?? [];
    final low = (d['low_attendance'] as List?) ?? [];
    final threshold = _i(d['low_attendance_threshold']);
    final empty = _i(att['total_records']) == 0 && _i(perf['results_count']) == 0;

    return [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppConstants.spaceSm,
        crossAxisSpacing: AppConstants.spaceSm,
        childAspectRatio: 1.9,
        children: [
          _kpi(l10n.statsStudents, '${_i(d['students_total'])}'),
          _kpi(l10n.statsAttendanceRate, _pct(att['rate'])),
          _kpi(l10n.statsAvgScore, _pct(perf['avg_percentage'])),
          _kpi(l10n.statsPassRate, _pct(perf['pass_rate'])),
          _kpi(l10n.statsTests, '${_i(perf['tests_count'])}'),
          _kpi(l10n.statsResults, '${_i(perf['results_count'])}'),
        ],
      ),
      const SizedBox(height: AppConstants.spaceMd),
      if (empty) _card(child: Center(child: Text(l10n.statsNoData, style: _t(12, color: AppConstants.onSurfaceVariant)))),
      _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(l10n.statsSectionAttendance),
          _kv(l10n.statsRecords, '${_i(att['total_records'])}'),
          _kv(l10n.statsPresent, '${_i(att['present'])}'),
          _kv(l10n.statsAbsent, '${_i(att['absent'])}'),
          _kv(l10n.statsLate, '${_i(att['late'])}'),
          _kv(l10n.statsAttendanceRate, _pct(att['rate']), bold: true),
          _kv(l10n.statsBelowThreshold(threshold), '${_i(d['below_threshold_count'])}'),
        ]),
      ),
      _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(l10n.statsSectionPerformance),
          _kv(l10n.statsAvgScore, _pct(perf['avg_percentage']), bold: true),
          _kv(l10n.statsHighest, _pct(perf['highest'])),
          _kv(l10n.statsLowest, _pct(perf['lowest'])),
          _kv(l10n.statsPassed, '${_i(perf['passed'])}'),
          _kv(l10n.statsFailed, '${_i(perf['failed'])}'),
          _kv(l10n.statsPassRate, _pct(perf['pass_rate'])),
          const SizedBox(height: 8),
          Text(l10n.statsGradeDistribution, style: _t(11, w: FontWeight.w800, color: AppConstants.onSurfaceVariant)),
          const SizedBox(height: 4),
          _table(
            dist.keys.toList(),
            [dist.values.map((v) => '${_i(v)}').toList()],
          ),
          const SizedBox(height: 6),
          Text(l10n.statsPassMarkNote(_i(d['pass_mark'])), style: _t(10, color: AppConstants.outline)),
        ]),
      ),
      if (byClass.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heading(l10n.statsByClass),
            _buildClassComparisonBars(byClass),
            const SizedBox(height: 8),
            _table(
              [l10n.statsColClass, l10n.statsColStudents, l10n.statsColAttendance, l10n.statsColAvg, l10n.statsColPass],
              byClass.map((r) => [r['class'].toString(), '${_i(r['students'])}', _pct(r['attendance_rate']), _pct(r['avg_score']), _pct(r['pass_rate'])]).toList(),
            ),
          ]),
        ),
      if (bySubject.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heading(l10n.statsBySubject),
            _buildSubjectComparisonBars(bySubject),
            const SizedBox(height: 8),
            _table(
              [l10n.statsColSubject, l10n.statsColAttendance, l10n.statsColAvg, l10n.statsColPass, l10n.statsColResults],
              bySubject.map((r) => [r['subject'].toString(), _pct(r['attendance_rate']), _pct(r['avg_score']), _pct(r['pass_rate']), '${_i(r['results'])}']).toList(),
            ),
          ]),
        ),
      if (timeline.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _heading(l10n.statsTimeline),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF7C3AED), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(l10n.statsSectionAttendance, style: _t(10.5, w: FontWeight.bold, color: const Color(0xFF7C3AED))),
                    const SizedBox(width: 10),
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(l10n.statsMarks, style: _t(10.5, w: FontWeight.bold, color: const Color(0xFF10B981))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            _TimelineLineChart(timeline: timeline),
            const SizedBox(height: 12),
            _table(
              [l10n.statsColPeriod, l10n.statsColAttendance, l10n.statsColAvg, l10n.statsColResults],
              timeline.map((r) => [r['label'].toString(), _pct(r['attendance_rate']), _pct(r['avg_score']), '${_i(r['results'])}']).toList(),
            ),
          ]),
        ),
      if (low.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heading(l10n.statsLowAttendance),
            _personList(low, (p) => _pct(p['rate']), (p) => '${p['class']} • ${l10n.statsAbsentCount(_i(p['absent']))}'),
          ]),
        ),
      if (top.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heading(l10n.statsTopPerformers),
            _personList(top, (p) => _pct(p['average']), (p) => '${p['class']} • ${_i(p['tests'])} ${l10n.statsColResults}'),
          ]),
        ),
      if (needs.isNotEmpty)
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heading(l10n.statsNeedsAttention),
            _personList(needs, (p) => _pct(p['average']), (p) => '${p['class']} • ${_i(p['tests'])} ${l10n.statsColResults}'),
          ]),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.statsTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppConstants.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          children: [
            _filters(l10n),
            if (_loading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AppConstants.primary)))
            else if (_error != null)
              _card(child: Center(child: Text(_error!, textAlign: TextAlign.center, style: _t(12, w: FontWeight.w700, color: AppConstants.error))))
            else if (_data != null)
              ..._results(l10n),
            SizedBox(height: MediaQuery.of(context).viewPadding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _buildClassComparisonBars(List<Map> items) {
    return Column(
      children: items.map((cls) {
        final name = cls['class']?.toString() ?? '';
        final att = _d(cls['attendance_rate']);
        final score = _d(cls['avg_score']);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(name, style: _t(11.5, w: FontWeight.bold)),
                  Text(AppLocalizations.of(context).statsAttMarksSummary(att.toStringAsFixed(0), score.toStringAsFixed(0)),
                      style: _t(10.5, color: AppConstants.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (att / 100.0).clamp(0.0, 1.0),
                  backgroundColor: AppConstants.surfaceContainerLow,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (score / 100.0).clamp(0.0, 1.0),
                  backgroundColor: AppConstants.surfaceContainerLow,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                  minHeight: 5,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubjectComparisonBars(List<Map> items) {
    return Column(
      children: items.map((subj) {
        final name = subj['subject']?.toString() ?? '';
        final att = _d(subj['attendance_rate']);
        final score = _d(subj['avg_score']);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(name, style: _t(11.5, w: FontWeight.bold)),
                  Text(AppLocalizations.of(context).statsAttMarksSummary(att.toStringAsFixed(0), score.toStringAsFixed(0)),
                      style: _t(10.5, color: AppConstants.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (att / 100.0).clamp(0.0, 1.0),
                  backgroundColor: AppConstants.surfaceContainerLow,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (score / 100.0).clamp(0.0, 1.0),
                  backgroundColor: AppConstants.surfaceContainerLow,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                  minHeight: 5,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _TimelineLineChart extends StatefulWidget {
  final List<Map> timeline;
  const _TimelineLineChart({Key? key, required this.timeline}) : super(key: key);

  @override
  State<_TimelineLineChart> createState() => _TimelineLineChartState();
}

class _TimelineLineChartState extends State<_TimelineLineChart> {
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    if (widget.timeline.isNotEmpty) {
      _selectedIndex = widget.timeline.length - 1;
    }
  }

  @override
  void didUpdateWidget(covariant _TimelineLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.timeline.isNotEmpty &&
        (_selectedIndex == null || _selectedIndex! >= widget.timeline.length)) {
      _selectedIndex = widget.timeline.length - 1;
    }
  }

  String _formatLabel(String raw, String locale) {
    try {
      if (raw.length == 10) {
        final d = DateTime.parse(raw);
        return DateFormat('d MMM', locale).format(d);
      } else if (raw.length == 7) {
        final d = DateTime.parse('$raw-01');
        return DateFormat('MMM', locale).format(d);
      }
    } catch (_) {}
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.timeline;
    if (pts.isEmpty) return const SizedBox.shrink();

    final locale = Localizations.localeOf(context).languageCode;
    final selected = _selectedIndex != null && _selectedIndex! < pts.length ? pts[_selectedIndex!] : pts.last;
    final attVal = _d(selected['attendance_rate']);
    final scoreVal = _d(selected['avg_score']);
    final resultsCount = _i(selected['results']);
    final dateLabel = _formatLabel(selected['label']?.toString() ?? '', locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF7C3AED).withOpacity(0.07),
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppLocalizations.of(context).statsSelectedDate(dateLabel),
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: AppConstants.onSurface)),
                  if (resultsCount > 0)
                    Text(AppLocalizations.of(context).statsTestsRecordedCount(resultsCount),
                        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))
                  else
                    Text(AppLocalizations.of(context).statsNoTestsOnDate,
                        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF7C3AED), shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text('${attVal.toStringAsFixed(1)}%',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF7C3AED))),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text(resultsCount > 0 ? '${scoreVal.toStringAsFixed(1)}%' : '—',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF10B981))),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            const h = 180.0;
            return GestureDetector(
              onTapDown: (details) => _handleTouch(details.localPosition.dx, w, pts.length),
              onPanUpdate: (details) => _handleTouch(details.localPosition.dx, w, pts.length),
              child: SizedBox(
                width: w,
                height: h,
                child: CustomPaint(
                  size: Size(w, h),
                  painter: _TimelineChartPainter(
                    timeline: pts,
                    selectedIndex: _selectedIndex,
                    labels: pts.map((p) => _formatLabel(p['label']?.toString() ?? '', locale)).toList(),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  void _handleTouch(double dx, double totalWidth, int count) {
    if (count <= 1) {
      setState(() => _selectedIndex = 0);
      return;
    }
    const leftPad = 34.0;
    const rightPad = 14.0;
    final chartWidth = totalWidth - leftPad - rightPad;
    final step = chartWidth / (count - 1);
    final relativeX = dx - leftPad;
    final idx = (relativeX / step).round().clamp(0, count - 1);
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }
}

class _TimelineChartPainter extends CustomPainter {
  final List<Map> timeline;
  final int? selectedIndex;
  final List<String> labels;

  _TimelineChartPainter({
    required this.timeline,
    required this.selectedIndex,
    required this.labels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0;
    const rightPad = 14.0;
    const topPad = 16.0;
    const bottomPad = 26.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final gridPaint = Paint()
      ..color = Colors.grey.withOpacity(0.18)
      ..strokeWidth = 1.0;

    final textStyle = GoogleFonts.inter(
      fontSize: 9,
      fontWeight: FontWeight.w600,
      color: Colors.grey.shade500,
    );

    final ySteps = [0, 25, 50, 75, 100];
    for (final pct in ySteps) {
      final y = topPad + (1.0 - (pct / 100.0)) * chartHeight;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);

      final textSpan = TextSpan(text: '$pct%', style: textStyle);
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 4, y - (tp.height / 2)));
    }

    final n = timeline.length;
    if (n == 0) return;

    final step = n > 1 ? chartWidth / (n - 1) : 0.0;
    double getY(num val) => topPad + (1.0 - (val / 100.0).clamp(0.0, 1.0)) * chartHeight;
    double getX(int idx) => n > 1 ? leftPad + idx * step : leftPad + chartWidth / 2;

    final attPoints = <Offset>[];
    final scorePoints = <Offset>[];
    final scoreValid = <bool>[];

    for (int i = 0; i < n; i++) {
      final x = getX(i);
      final attVal = _d(timeline[i]['attendance_rate']);
      final scoreVal = _d(timeline[i]['avg_score']);
      final hasTest = _i(timeline[i]['results']) > 0;

      attPoints.add(Offset(x, getY(attVal)));
      scorePoints.add(Offset(x, getY(scoreVal)));
      scoreValid.add(hasTest);
    }

    const attColor = Color(0xFF7C3AED);
    final attLinePaint = Paint()
      ..color = attColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final attPath = Path();
    attPath.moveTo(attPoints[0].dx, attPoints[0].dy);
    for (int i = 1; i < n; i++) {
      final prev = attPoints[i - 1];
      final curr = attPoints[i];
      final cX = (prev.dx + curr.dx) / 2;
      attPath.cubicTo(cX, prev.dy, cX, curr.dy, curr.dx, curr.dy);
    }

    final attFillPath = Path.from(attPath)
      ..lineTo(attPoints.last.dx, topPad + chartHeight)
      ..lineTo(attPoints.first.dx, topPad + chartHeight)
      ..close();

    final attFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [attColor.withOpacity(0.18), attColor.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight));

    canvas.drawPath(attFillPath, attFillPaint);
    canvas.drawPath(attPath, attLinePaint);

    const scoreColor = Color(0xFF10B981);
    final scoreLinePaint = Paint()
      ..color = scoreColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final scorePath = Path();
    bool started = false;
    for (int i = 0; i < n; i++) {
      if (!started) {
        scorePath.moveTo(scorePoints[i].dx, scorePoints[i].dy);
        started = true;
      } else {
        final prev = scorePoints[i - 1];
        final curr = scorePoints[i];
        final cX = (prev.dx + curr.dx) / 2;
        scorePath.cubicTo(cX, prev.dy, cX, curr.dy, curr.dx, curr.dy);
      }
    }

    final scoreFillPath = Path.from(scorePath)
      ..lineTo(scorePoints.last.dx, topPad + chartHeight)
      ..lineTo(scorePoints.first.dx, topPad + chartHeight)
      ..close();

    final scoreFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [scoreColor.withOpacity(0.14), scoreColor.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight));

    canvas.drawPath(scoreFillPath, scoreFillPaint);
    canvas.drawPath(scorePath, scoreLinePaint);

    if (selectedIndex != null && selectedIndex! < n) {
      final selX = getX(selectedIndex!);
      final guidePaint = Paint()
        ..color = Colors.grey.withOpacity(0.35)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(selX, topPad), Offset(selX, topPad + chartHeight), guidePaint);
    }

    final dotFill = Paint()..color = Colors.white;
    for (int i = 0; i < n; i++) {
      final isSel = selectedIndex == i;

      final attPt = attPoints[i];
      if (isSel) {
        canvas.drawCircle(attPt, 7.0, Paint()..color = attColor.withOpacity(0.25));
      }
      canvas.drawCircle(attPt, isSel ? 4.5 : 3.5, dotFill);
      canvas.drawCircle(attPt, isSel ? 4.5 : 3.5, Paint()..color = attColor..style = PaintingStyle.stroke..strokeWidth = isSel ? 2.5 : 1.8);

      final scorePt = scorePoints[i];
      if (scoreValid[i] || n <= 8) {
        if (isSel) {
          canvas.drawCircle(scorePt, 7.0, Paint()..color = scoreColor.withOpacity(0.25));
        }
        canvas.drawCircle(scorePt, isSel ? 4.5 : 3.5, dotFill);
        canvas.drawCircle(scorePt, isSel ? 4.5 : 3.5, Paint()..color = scoreColor..style = PaintingStyle.stroke..strokeWidth = isSel ? 2.5 : 1.8);
      }
    }

    final maxLabels = (chartWidth / 44).floor().clamp(2, n);
    final labelStride = (n / maxLabels).ceil().clamp(1, n);

    for (int i = 0; i < n; i++) {
      if (i == 0 || i == n - 1 || i % labelStride == 0 || i == selectedIndex) {
        final x = getX(i);
        final isSel = selectedIndex == i;
        final lbl = labels[i];
        final span = TextSpan(
          text: lbl,
          style: GoogleFonts.inter(
            fontSize: isSel ? 9.5 : 8.5,
            fontWeight: isSel ? FontWeight.w900 : FontWeight.w600,
            color: isSel ? attColor : Colors.grey.shade600,
          ),
        );
        final tp = TextPainter(text: span, textDirection: TextDirection.ltr);
        tp.layout();
        tp.paint(canvas, Offset(x - tp.width / 2, size.height - bottomPad + 6));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TimelineChartPainter oldDelegate) {
    return oldDelegate.timeline != timeline ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.labels != labels;
  }
}

