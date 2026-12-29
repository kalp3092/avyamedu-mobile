import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../utils/leave_l10n.dart';

class LeaveApprovalScreen extends StatefulWidget {
  const LeaveApprovalScreen({Key? key}) : super(key: key);

  @override
  State<LeaveApprovalScreen> createState() => _LeaveApprovalScreenState();
}

class _LeaveApprovalScreenState extends State<LeaveApprovalScreen> {
  String _roleLabel(AppLocalizations l10n, String role) {
    switch (role) {
      case 'superadmin':
        return l10n.settingsRoleSuperadmin;
      case 'admin':
        return l10n.settingsRoleAdmin;
      case 'teacher':
        return l10n.settingsRoleTeacher;
      case 'student':
        return l10n.settingsRoleStudent;
      default:
        return role;
    }
  }

  bool _isLoading = false;
  List<dynamic> _leaves = [];
  String _filter = 'pending';

  @override
  void initState() {
    super.initState();
    _fetchLeaves();
  }

  Future<void> _fetchLeaves() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/leave', params: _filter == 'all' ? null : {'status': _filter});
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _leaves = data);
      }
    } catch (e) {
      print('Failed to load leave requests: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _actOnLeave(String id, String status) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final l10n = AppLocalizations.of(context);
    try {
      await apiService.patch('/leave/$id', {'status': status});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'approved' ? l10n.teacherLeaveActionApproved : l10n.teacherLeaveActionRejected), backgroundColor: status == 'approved' ? AppConstants.emerald : AppConstants.error),
      );
      _fetchLeaves();
    } catch (e) {
      print('Failed to update leave: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).teacherLeaveActionFailed)));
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
          l10n.adminLeaveTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        actions: [
          PopupMenuButton<String>(
            initialValue: _filter,
            onSelected: (value) {
              setState(() => _filter = value);
              _fetchLeaves();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'pending', child: Text(l10n.leaveFilterPending)),
              PopupMenuItem(value: 'approved', child: Text(l10n.adminLeaveFilterApproved)),
              PopupMenuItem(value: 'rejected', child: Text(l10n.adminLeaveFilterRejected)),
              PopupMenuItem(value: 'all', child: Text(l10n.leaveFilterAll)),
            ],
            icon: const Icon(Icons.filter_list, color: AppConstants.primary),
          ),
          const LanguageToggle(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : _leaves.isEmpty
              ? Center(
                  child: Text(
                    l10n.adminLeaveNoRequestsFound(_filter == 'all'
                        ? ''
                        : _filter == 'pending'
                            ? l10n.leaveFilterPending
                            : _filter == 'approved'
                                ? l10n.adminLeaveFilterApproved
                                : l10n.adminLeaveFilterRejected),
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchLeaves,
                  color: AppConstants.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    itemCount: _leaves.length,
                    itemBuilder: (context, index) {
                      final leave = _leaves[index];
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
                                        '${_roleLabel(l10n, userInfo?['role']?.toString() ?? '')} • ${localizeLeaveType(l10n, leave['leave_type']?.toString() ?? '')}',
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
                                      onPressed: () => _actOnLeave(id, 'rejected'),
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
                                      onPressed: () => _actOnLeave(id, 'approved'),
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
                ),
    );
  }
}
