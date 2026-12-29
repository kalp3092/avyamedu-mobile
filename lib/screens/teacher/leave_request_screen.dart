import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../utils/leave_l10n.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({Key? key}) : super(key: key);

  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ---- "Apply for Leave" tab state (teacher's own requests) ----
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSubmitting = false;
  bool _isLoadingHistory = false;
  List<dynamic> _leaveHistory = [];
  String _leaveType = 'Sick Leave';

  final List<String> _leaveTypes = ['Sick Leave', 'Casual Leave', 'Emergency Leave', 'Other'];

  // ---- "Student Leaves" tab state (approve/reject) ----
  bool _studentLoading = false;
  List<dynamic> _studentLeaves = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchLeaveHistory();
    _fetchStudentLeaves();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaveHistory() async {
    setState(() => _isLoadingHistory = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await apiService.get('/leave', params: {
        'user_id': authProvider.user?.id ?? ''
      });
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _leaveHistory = data);
      }
    } catch (e) {
      print('Failed to load leave history: $e');
    }
    setState(() => _isLoadingHistory = false);
  }

  // Same approach as the web app: fetch every leave request in the tenant
  // and keep only the ones raised by students.
  Future<void> _fetchStudentLeaves() async {
    setState(() => _studentLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/leave');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final filtered = data.where((item) => item['user']?['role'] == 'student').toList();
        setState(() => _studentLeaves = filtered);
      }
    } catch (e) {
      print('Failed to load student leave requests: $e');
    }
    setState(() => _studentLoading = false);
  }

  Future<void> _actOnStudentLeave(String id, String status) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.patch('/leave/$id', {'status': status});
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'approved' ? l10n.teacherLeaveActionApproved : l10n.teacherLeaveActionRejected), backgroundColor: status == 'approved' ? AppConstants.emerald : AppConstants.error),
      );
      _fetchStudentLeaves();
    } catch (e) {
      print('Failed to update student leave: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherLeaveActionFailed)));
    }
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = null;
        }
      });
    }
  }

  Future<void> _selectEndDate() async {
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).teacherLeaveSelectStartFirst)),
      );
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate!,
      firstDate: _startDate!,
      lastDate: _startDate!.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _submitLeave() async {
    if (!_formKey.currentState!.validate() || _startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).teacherLeaveFillAllFields)),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    final l10n = AppLocalizations.of(context);
    final startStr = _startDate!.toIso8601String().substring(0, 10);
    final endStr = _endDate!.toIso8601String().substring(0, 10);

    try {
      final response = await apiService.post('/leave', {
        'leave_type': _leaveType,
        'start_date': startStr,
        'end_date': endStr,
        'reason': _reasonController.text.trim(),
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.leaveSubmitSuccess),
            backgroundColor: AppConstants.emerald,
          ),
        );
        _reasonController.clear();
        setState(() {
          _startDate = null;
          _endDate = null;
        });
        _fetchLeaveHistory();
      } else {
        throw Exception('Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Failed to submit leave: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.teacherLeaveSubmitFailedConnectivity),
          backgroundColor: AppConstants.error,
        ),
      );
    }

    setState(() => _isSubmitting = false);
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppConstants.emerald;
      case 'rejected':
        return AppConstants.error;
      default:
        return Colors.orange;
    }
  }

  String _leaveTypeLabel(AppLocalizations l10n, String type) {
    switch (type) {
      case 'Sick Leave':
        return l10n.teacherLeaveTypeSick;
      case 'Casual Leave':
        return l10n.teacherLeaveTypeCasual;
      case 'Emergency Leave':
        return l10n.teacherLeaveTypeEmergency;
      default:
        return l10n.teacherLeaveTypeOther;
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
          l10n.teacherLeaveTitle,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        actions: const [LanguageToggle()],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppConstants.primary,
          unselectedLabelColor: AppConstants.onSurfaceVariant,
          indicatorColor: AppConstants.primary,
          labelStyle: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
          unselectedLabelStyle: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
          tabs: [
            Tab(text: l10n.teacherLeaveTabStudent),
            Tab(text: l10n.teacherLeaveTabApply),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStudentLeavesTab(l10n),
          _buildApplyForLeaveTab(l10n),
        ],
      ),
    );
  }

  Widget _buildStudentLeavesTab(AppLocalizations l10n) {
    if (_studentLoading) {
      return const Center(child: CircularProgressIndicator(color: AppConstants.primary));
    }
    if (_studentLeaves.isEmpty) {
      return Center(
        child: Text(
          l10n.teacherLeaveNoStudentRequests,
          style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchStudentLeaves,
      color: AppConstants.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        itemCount: _studentLeaves.length,
        itemBuilder: (context, index) {
          final leave = _studentLeaves[index];
          final id = leave['id'].toString();
          final status = leave['status']?.toString() ?? 'pending';
          final userInfo = leave['user'] as Map<String, dynamic>?;
          final name = userInfo?['full_name']?.toString() ?? l10n.teacherLeaveUnknownName;
          final isPending = status == 'pending';

          return Container(
            margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            decoration: BoxDecoration(
              color: AppConstants.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppConstants.primary.withOpacity(0.08),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.onSurface))),
                          Text(
                            l10n.teacherLeaveStudentLabel(localizeLeaveType(l10n, leave['leave_type']?.toString() ?? '')),
                            style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      label: localizeLeaveStatus(l10n, status),
                      color: status == 'approved' ? AppConstants.emerald : (status == 'rejected' ? AppConstants.error : AppConstants.amber),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    leave['reason']?.toString() ?? '',
                    style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 12, color: AppConstants.onSurface, fontWeight: FontWeight.w500)),
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  l10n.teacherLeaveDateRangeLabel(leave['start_date']?.toString() ?? '', leave['end_date']?.toString() ?? ''),
                  style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, color: AppConstants.onSurfaceVariant, fontWeight: FontWeight.w700)),
                ),
                if (isPending) ...[
                  const SizedBox(height: AppConstants.spaceSm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _actOnStudentLeave(id, 'rejected'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConstants.error,
                            side: const BorderSide(color: AppConstants.error),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(l10n.teacherLeaveReject, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _actOnStudentLeave(id, 'approved'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: Text(l10n.teacherLeaveApprove, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildApplyForLeaveTab(AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Leave Application Card Form
          Form(
            key: _formKey,
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.0),
                side: const BorderSide(color: AppConstants.outlineVariant, width: 0.5),
              ),
              color: AppConstants.surfaceContainerLowest,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.teacherLeaveRequestDetails,
                      style: GoogleFonts.inter(
                        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Leave Type Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _leaveTypes.map((type) {
                        final selected = _leaveType == type;
                        return ChoiceChip(
                          label: Text(_leaveTypeLabel(l10n, type)),
                          selected: selected,
                          selectedColor: AppConstants.primary.withOpacity(0.12),
                          labelStyle: GoogleFonts.inter(
                            textStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: selected ? AppConstants.primary : AppConstants.onSurfaceVariant,
                            ),
                          ),
                          onSelected: (_) => setState(() => _leaveType = type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Date Pickers Row
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _selectStartDate,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14.0),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
                            ),
                            child: _startDate == null
                                ? Text.rich(
                                    TextSpan(text: l10n.teacherLeaveStartDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold), children: const [
                                      TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                                    ]),
                                  )
                                : Text(
                                    '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}',
                                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceSm),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _selectEndDate,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14.0),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
                            ),
                            child: _endDate == null
                                ? Text.rich(
                                    TextSpan(text: l10n.teacherLeaveEndDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold), children: const [
                                      TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                                    ]),
                                  )
                                : Text(
                                    '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}',
                                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Reason Input
                    TextFormField(
                      controller: _reasonController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        label: Text.rich(TextSpan(text: l10n.leaveReasonLabel, children: const [
                          TextSpan(text: ' *', style: TextStyle(color: AppConstants.error)),
                        ])),
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16.0),
                          borderSide: const BorderSide(color: AppConstants.outlineVariant),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.teacherLeaveReasonRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitLeave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              l10n.leaveSubmitButton,
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),

          // History Header
          Text(
            l10n.leaveHistoryHeader,
            style: GoogleFonts.inter(
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),

          // History List
          _isLoadingHistory
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppConstants.spaceLg),
                    child: CircularProgressIndicator(color: AppConstants.primary),
                  ),
                )
              : _leaveHistory.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceLg),
                        child: Text(
                          l10n.teacherLeaveNoPastRequests,
                          style: GoogleFonts.inter(color: AppConstants.onSurfaceVariant),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _leaveHistory.length,
                      itemBuilder: (context, index) {
                        final leave = _leaveHistory[index];
                        final status = leave['status']?.toString() ?? 'pending';
                        final statusColor = _getStatusColor(status);

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                            side: const BorderSide(color: AppConstants.outlineVariant, width: 0.5),
                          ),
                          color: AppConstants.surfaceContainerLowest,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(AppConstants.spaceMd),
                            title: Text(
                              leave['reason'] ?? l10n.teacherLeaveDefaultReason,
                              style: GoogleFonts.inter(
                                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppConstants.onSurface),
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                l10n.teacherLeaveDurationLabel(leave['start_date']?.toString() ?? '', leave['end_date']?.toString() ?? ''),
                                style: GoogleFonts.inter(
                                  textStyle: const TextStyle(fontSize: 11, color: AppConstants.onSurfaceVariant),
                                ),
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Text(
                                localizeLeaveStatus(l10n, status).toUpperCase(),
                                style: GoogleFonts.inter(
                                  textStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: statusColor),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }
}
