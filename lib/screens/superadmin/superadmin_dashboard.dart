import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/cache_service.dart';
import '../../widgets/greeting_header.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/account_switch_sheet.dart';
import '../../widgets/role_bottom_nav.dart';
import '../shared/notifications_screen.dart';
import '../shared/settings_screen.dart';
import 'payments_screen.dart';
import 'organizations_screen.dart';
import '../../utils/money.dart';
import '../../widgets/dashboard_drawer.dart';
import '../../l10n/generated/app_localizations.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({Key? key}) : super(key: key);

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _totalAdmins = 0;
  int _totalTeachers = 0;
  int _totalStudents = 0;
  int _unreadNotifs = 0;
  double _totalRevenue = 0;
  bool _isLoading = false;
  List<dynamic> _recentPayments = [];

  @override
  void initState() {
    super.initState();
    final cachedAnalytics = CacheService.getJson('/superadmin/analytics');
    if (cachedAnalytics is Map) {
      _applyAnalytics(cachedAnalytics);
    }
    final cachedPayments = CacheService.getJson('/superadmin/payments');
    if (cachedPayments is List) {
      _applyPayments(cachedPayments);
    }
    _fetchDashboardData();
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

  void _applyAnalytics(dynamic data) {
    if (data is! Map) return;
    _totalAdmins = data['total_admins'] ?? 0;
    _totalTeachers = data['total_teachers'] ?? 0;
    _totalStudents = data['total_students'] ?? 0;
  }

  void _applyPayments(dynamic data) {
    if (data is! List) return;
    _recentPayments = data.take(5).toList();
    _totalRevenue = data
        .where((p) => (p['status']?.toString() ?? '') == 'paid')
        .fold<double>(0, (sum, p) => sum + ((p['amount'] ?? 0) as num).toDouble());
  }

  Future<void> _fetchDashboardData({bool forceRefresh = false}) async {
    final hasCache = CacheService.getJson('/superadmin/analytics') != null;
    if (!hasCache) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);

    try {
      final analyticsRes = await apiService.getCached(
        '/superadmin/analytics',
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted) setState(() => _applyAnalytics(cached));
        },
      );
      if (analyticsRes.statusCode == 200 && mounted) {
        final data = jsonDecode(analyticsRes.body);
        setState(() => _applyAnalytics(data));
      }

      final paymentsRes = await apiService.getCached(
        '/superadmin/payments',
        freshFor: const Duration(seconds: 60),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted) setState(() => _applyPayments(cached));
        },
      );
      if (paymentsRes.statusCode == 200 && mounted) {
        final List data = jsonDecode(paymentsRes.body);
        setState(() => _applyPayments(data));
      }

      final unreadRes = await apiService.getCached(
        '/notifications/unread-count',
        freshFor: const Duration(seconds: 30),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is Map) setState(() => _unreadNotifs = cached['count'] ?? 0);
        },
      );
      if (unreadRes.statusCode == 200 && mounted) {
        final data = jsonDecode(unreadRes.body);
        setState(() => _unreadNotifs = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to load superadmin dashboard data: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // Called after returning from NotificationsScreen so the bell's dot
  // reflects any reads made there.
  Future<void> _refreshUnreadCount() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final unreadRes = await apiService.get('/notifications/unread-count');
      if (unreadRes.statusCode == 200 && mounted) {
        final data = jsonDecode(unreadRes.body);
        setState(() => _unreadNotifs = data['count'] ?? 0);
      }
    } catch (e) {
      print('Failed to refresh unread count: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: DashboardDrawer(
        unreadNotificationsCount: _unreadNotifs,
        onNotificationsClosed: _refreshUnreadCount,
      ),
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final authProvider = Provider.of<AuthProvider>(context, listen: false);
            await Future.wait([
              authProvider.refreshProfile(),
              _fetchDashboardData(forceRefresh: true),
            ]);
          },
          color: AppConstants.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GreetingHeader(
                  name: user?.fullName ?? l10n.settingsRoleSuperadmin,
                  roleLabel: l10n.settingsRoleSuperadmin,
                  avatarUrl: user?.avatar,
                  unreadCount: _unreadNotifs,
                  onBellTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                    if (mounted) _refreshUnreadCount();
                  },
                  onAvatarTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  onSwitchProfile: () => showAccountSwitchSheet(context),
                  onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                HeroBanner(
                  eyebrow: l10n.superAdminDashRevenueOverview,
                  title: l10n.superAdminDashRevenueCollectedTitle(formatRupees(_totalRevenue)),
                  icon: Icons.payments_rounded,
                  footer: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                    icon: const Icon(Icons.receipt_long_outlined, size: 16),
                    label: Text(l10n.superAdminDashViewPaymentsHistory, style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppConstants.spaceMd,
                  crossAxisSpacing: AppConstants.spaceMd,
                  childAspectRatio: 1.35,
                  children: [
                    StatCard(icon: Icons.shield, color: AppConstants.primary, value: '$_totalAdmins', label: l10n.superAdminDashTotalAdmins),
                    StatCard(icon: Icons.badge, color: Colors.blueAccent, value: '$_totalTeachers', label: l10n.adminDashTotalTeachers),
                    StatCard(icon: Icons.school, color: AppConstants.emerald, value: '$_totalStudents', label: l10n.teacherDashTotalStudents),
                    StatCard(
                      icon: Icons.payments,
                      color: AppConstants.amber,
                      value: formatRupees(_totalRevenue),
                      label: l10n.superAdminDashRevenueCollectedLabel,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceLg),

                SectionHeader(title: l10n.superAdminDashQuickActions),
                const SizedBox(height: AppConstants.spaceSm),
                _quickActionRow(
                  icon: Icons.apartment_rounded,
                  title: l10n.superAdminDashManageOrgs,
                  subtitle: l10n.superAdminDashManageOrgsDesc,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrganizationsScreen())),
                ),
                const SizedBox(height: 8),
                _quickActionRow(
                  icon: Icons.credit_card,
                  title: l10n.superAdminDashViewPaymentsLedger,
                  subtitle: l10n.superAdminDashViewPaymentsLedgerDesc,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                ),
                const SizedBox(height: AppConstants.spaceLg),

                SectionHeader(
                  title: l10n.superAdminDashRecentPayments,
                  actionLabel: _recentPayments.isNotEmpty ? l10n.studentDashViewAll : null,
                  onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppConstants.spaceLg),
                    child: Center(child: CircularProgressIndicator(color: AppConstants.primary)),
                  )
                else if (_recentPayments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceLg),
                    decoration: BoxDecoration(
                      color: AppConstants.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
                    ),
                    child: Center(
                      child: Text(l10n.superAdminDashNoPaymentRecords, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant)),
                    ),
                  )
                else
                  ..._recentPayments.map((p) {
                    final status = p['status']?.toString() ?? 'pending';
                    return ListItemCard(
                      leadingIcon: Icons.receipt_long,
                      leadingColor: _statusColor(status),
                      title: p['student_name']?.toString() ?? l10n.superAdminDashUnknownStudent,
                      subtitle: '${p['invoice_number'] ?? ''} • ${formatRupees(num.tryParse('${p['amount']}') ?? 0)}',
                      trailing: StatusPill(label: _statusLabel(l10n, status), color: _statusColor(status)),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                    );
                  }),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const RoleBottomNav(active: NavTab.home),
    );
  }

  Widget _quickActionRow({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppConstants.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppConstants.primary, size: 18),
            ),
            const SizedBox(width: AppConstants.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                  const SizedBox(height: 2),
                  Text(subtitle, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppConstants.outline),
          ],
        ),
      ),
    );
  }
}
