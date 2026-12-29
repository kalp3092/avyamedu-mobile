import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../utils/leave_l10n.dart';

class StudentLeaveRequestScreen extends StatefulWidget {
  const StudentLeaveRequestScreen({Key? key}) : super(key: key);

  @override
  State<StudentLeaveRequestScreen> createState() => _StudentLeaveRequestScreenState();
}

class _StudentLeaveRequestScreenState extends State<StudentLeaveRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  String _leaveMode = 'full'; // full | single
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _singleDate;

  bool _isSubmitting = false;
  bool _isLoadingHistory = false;
  List<dynamic> _leaveHistory = [];
  String _filterStatus = 'all'; // all | pending
  String? _message;
  bool _messageIsSuccess = false;

  @override
  void initState() {
    super.initState();
    _fetchLeaveHistory();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaveHistory() async {
    setState(() => _isLoadingHistory = true);

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await apiService.get('/leave', params: {'user_id': authProvider.user?.id ?? ''});
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _leaveHistory = data);
      }
    } catch (e) {
      print('Failed to load leave history: $e');
    }

    setState(() => _isLoadingHistory = false);
  }

  List<dynamic> get _filteredHistory {
    if (_filterStatus == 'pending') {
      return _leaveHistory.where((item) => item['status'] == 'pending').toList();
    }
    return _leaveHistory;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (_leaveMode == 'single') {
        _singleDate = picked;
      } else if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate!)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _handleSubmit() async {
    setState(() => _message = null);
    final l10n = AppLocalizations.of(context);

    if (_reasonController.text.trim().isEmpty) {
      setState(() => _message = l10n.leaveReasonRequired);
      return;
    }

    String start;
    String end;
    String type;

    if (_leaveMode == 'full') {
      if (_startDate == null || _endDate == null) {
        setState(() => _message = l10n.leaveDatesRequired);
        return;
      }
      start = _fmt(_startDate!);
      end = _fmt(_endDate!);
      type = 'Full Day';
    } else {
      if (_singleDate == null) {
        setState(() => _message = l10n.leaveDateRequired);
        return;
      }
      start = _fmt(_singleDate!);
      end = start;
      type = 'Single Day';
    }

    setState(() => _isSubmitting = true);

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.post('/leave', {
        'leave_type': type,
        'start_date': start,
        'end_date': end,
        'reason': _reasonController.text.trim(),
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _message = l10n.leaveSubmitSuccess;
          _messageIsSuccess = true;
          _reasonController.clear();
          _startDate = null;
          _endDate = null;
          _singleDate = null;
        });
        _fetchLeaveHistory();
      } else {
        setState(() {
          _message = l10n.leaveSubmitFailed;
          _messageIsSuccess = false;
        });
      }
    } catch (e) {
      setState(() {
        _message = l10n.leaveSubmitFailed;
        _messageIsSuccess = false;
      });
    }

    setState(() => _isSubmitting = false);
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      default:
        return Icons.pending_rounded;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return AppConstants.primary;
      case 'rejected':
        return AppConstants.error;
      default:
        return AppConstants.amber;
    }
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
        title: Text(
          l10n.leaveRequestTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        actions: const [LanguageToggle()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_message != null)
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                decoration: BoxDecoration(
                  color: _messageIsSuccess ? AppConstants.primaryContainer : AppConstants.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    textStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _messageIsSuccess ? AppConstants.onPrimaryContainer : AppConstants.primary,
                    ),
                  ),
                ),
              ),

            // Request Leave Form
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppConstants.outlineVariant),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.leaveRequestLeaveHeader,
                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Mode toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppConstants.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        border: Border.all(color: AppConstants.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          _modeButton('full', l10n.leaveModeMultipleDays),
                          _modeButton('single', l10n.leaveModeSingleDay),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    if (_leaveMode == 'full')
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickDate(isStart: true),
                              child: _startDate == null
                                  ? Text.rich(TextSpan(text: l10n.leaveFromDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold), children: const [
                                      TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                                    ]))
                                  : Text(_fmt(_startDate!), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickDate(isStart: false),
                              child: _endDate == null
                                  ? Text.rich(TextSpan(text: l10n.leaveToDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold), children: const [
                                      TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                                    ]))
                                  : Text(_fmt(_endDate!), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      )
                    else
                      OutlinedButton(
                        onPressed: () => _pickDate(isStart: true),
                        child: _singleDate == null
                            ? Text.rich(TextSpan(text: l10n.leaveSelectDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold), children: const [
                                TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                              ]))
                            : Text(_fmt(_singleDate!), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    const SizedBox(height: AppConstants.spaceMd),

                    TextFormField(
                      controller: _reasonController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        label: Text.rich(TextSpan(text: l10n.leaveReasonLabel, children: const [
                          TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                        ])),
                        alignLabelWithHint: true,
                        hintText: l10n.leaveReasonHint,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      icon: _isSubmitting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded, size: 16),
                      label: Text(
                        _isSubmitting ? l10n.leaveSubmitting : l10n.leaveSubmitButton,
                        style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),

            // Leave History
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.leaveHistoryHeader,
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface)),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                    border: Border.all(color: AppConstants.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      _filterButton('all', l10n.leaveFilterAll),
                      _filterButton('pending', l10n.leaveFilterPending),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm),

            _isLoadingHistory
                ? const Center(child: Padding(padding: EdgeInsets.all(AppConstants.spaceLg), child: CircularProgressIndicator()))
                : _filteredHistory.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(AppConstants.spaceLg),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                        ),
                        child: Text(
                          l10n.leaveNoRequestsFound,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant)),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _filteredHistory.length,
                        separatorBuilder: (_, __) => const SizedBox(height: AppConstants.spaceSm),
                        itemBuilder: (context, index) {
                          final item = _filteredHistory[index];
                          final status = item['status']?.toString() ?? 'pending';
                          final start = item['start_date']?.toString() ?? '';
                          final end = item['end_date']?.toString() ?? '';
                          final color = _statusColor(status);

                          return Container(
                            padding: const EdgeInsets.all(AppConstants.spaceMd),
                            decoration: BoxDecoration(
                              color: AppConstants.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                              border: Border.all(color: AppConstants.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _tag(localizeLeaveType(l10n, item['leave_type']?.toString() ?? ''), AppConstants.secondary),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(_statusIcon(status), size: 10, color: color),
                                              const SizedBox(width: 3),
                                              Text(
                                                localizeLeaveStatus(l10n, status).toUpperCase(),
                                                style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      start == end ? start : '$start - $end',
                                      style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.onSurfaceVariant)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8.0),
                                Text(
                                  item['reason']?.toString() ?? '',
                                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppConstants.onSurface)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton(String value, String label) {
    final isActive = _leaveMode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _leaveMode = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppConstants.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppConstants.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterButton(String value, String label) {
    final isActive = _filterStatus == value;
    return GestureDetector(
      onTap: () => setState(() => _filterStatus = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? AppConstants.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isActive ? [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 4)] : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isActive ? AppConstants.primary : AppConstants.onSurfaceVariant),
          ),
        ),
      ),
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.primary, letterSpacing: 0.3)),
      ),
    );
  }
}
