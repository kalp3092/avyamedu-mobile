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

class AdminsListScreen extends StatefulWidget {
  const AdminsListScreen({Key? key}) : super(key: key);

  @override
  State<AdminsListScreen> createState() => _AdminsListScreenState();
}

class _AdminsListScreenState extends State<AdminsListScreen> {
  bool _isLoading = false;
  List<dynamic> _admins = [];

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    setState(() => _isLoading = true);
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/superadmin/admins');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => _admins = data);
      }
    } catch (e) {
      print('Failed to load admins: $e');
    }
    setState(() => _isLoading = false);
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
          l10n.superAdminAdminsTitle,
          style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : _admins.isEmpty
              ? Center(child: Text(l10n.superAdminAdminsNoneFound, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)))
              : RefreshIndicator(
                  onRefresh: _fetchAdmins,
                  color: AppConstants.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    itemCount: _admins.length,
                    itemBuilder: (context, index) {
                      final admin = _admins[index];
                      final isActive = admin['is_active'] == true;
                      return ListItemCard(
                        leadingIcon: Icons.shield_outlined,
                        leadingColor: AppConstants.primary,
                        title: admin['full_name']?.toString() ?? l10n.adminDashAdminFallback,
                        subtitle: '${admin['email'] ?? ''} • ${admin['phone'] ?? ''}',
                        trailing: StatusPill(label: isActive ? l10n.superAdminAdminsActive : l10n.superAdminAdminsPaused, color: isActive ? AppConstants.emerald : AppConstants.error),
                      );
                    },
                  ),
                ),
    );
  }
}
