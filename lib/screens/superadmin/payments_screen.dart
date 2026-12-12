import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../utils/money.dart';
import '../../services/api_service.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({Key? key}) : super(key: key);

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  bool _isLoading = false;
  List<dynamic> _payments = [];

  @override
  void initState() {
    super.initState();
    _fetchPayments();
  }

  Future<void> _fetchPayments() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/superadmin/payments');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _payments = data);
      }
    } catch (e) {
      print('Failed to load payments: $e');
    }
    setState(() => _isLoading = false);
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return AppConstants.emerald;
      case 'failed':
        return AppConstants.error;
      default:
        return AppConstants.amber;
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return l10n.superAdminDashStatusPaid;
      case 'failed':
        return l10n.superAdminDashStatusFailed;
      default:
        return l10n.superAdminDashStatusPending;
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
          l10n.superAdminPaymentsTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : _payments.isEmpty
              ? Center(child: Text(l10n.superAdminPaymentsNoneFound, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)))
              : RefreshIndicator(
                  onRefresh: _fetchPayments,
                  color: AppConstants.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    itemCount: _payments.length,
                    itemBuilder: (context, index) {
                      final p = _payments[index];
                      final status = p['status']?.toString() ?? 'pending';
                      return ListItemCard(
                        leadingIcon: Icons.receipt_long,
                        leadingColor: _statusColor(status),
                        title: p['student_name']?.toString() ?? l10n.superAdminDashUnknownStudent,
                        subtitle: '${p['invoice_number'] ?? ''} • ${p['method'] ?? ''}',
                        trailing: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatRupees(num.tryParse('${p['amount']}') ?? 0),
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.onSurface)),
                            ),
                            const SizedBox(height: 4.0),
                            StatusPill(label: _statusLabel(l10n, status), color: _statusColor(status)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
