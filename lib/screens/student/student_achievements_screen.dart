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

class _Badge {
  final IconData icon;
  final String title;
  final String description;
  final bool unlocked;

  const _Badge({required this.icon, required this.title, required this.description, required this.unlocked});
}

class StudentAchievementsScreen extends StatefulWidget {
  const StudentAchievementsScreen({Key? key}) : super(key: key);

  @override
  State<StudentAchievementsScreen> createState() => _StudentAchievementsScreenState();
}

class _StudentAchievementsScreenState extends State<StudentAchievementsScreen> {
  bool _isLoading = true;
  double _attendancePct = 0.0;
  double _avgScore = 0.0;
  int _lateCount = 0;
  int? _classRank;
  Map<String, dynamic> _attendancePoints = {'total_attendance_points': 0, 'current_streak': 0};
  int _totalPoints = 0;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _applyStudentStats(dynamic data) {
    if (data is! Map) return;
    _attendancePct = (data['attendance_percentage'] ?? 0).toDouble();
    _avgScore = (data['average_score'] ?? 0).toDouble();
    _classRank = data['class_rank'] is int ? data['class_rank'] : (data['class_rank'] as num?)?.toInt();
    _attendancePoints = data['attendance_points'] != null ? Map<String, dynamic>.from(data['attendance_points']) : _attendancePoints;
    _totalPoints = data['total_points'] is int ? data['total_points'] : (data['total_points'] as num?)?.round() ?? _totalPoints;
  }

  Future<void> _fetchData({bool forceRefresh = false}) async {
    if (forceRefresh || _totalPoints == 0) {
      setState(() => _isLoading = true);
    }
    final apiService = Provider.of<ApiService>(context, listen: false);
    final user = Provider.of<AuthProvider>(context, listen: false).user;

    try {
      if (user?.studentId != null) {
        final statsRes = await apiService.getCached(
          '/students/${user!.studentId}/stats',
          freshFor: const Duration(seconds: 60),
          forceRefresh: forceRefresh,
          onCacheHit: (cached) {
            if (mounted) {
              setState(() {
                _applyStudentStats(cached);
                _isLoading = false;
              });
            }
          },
        );
        if (statsRes.statusCode == 200) {
          _applyStudentStats(jsonDecode(statsRes.body));
        }
      }
      if (user?.id != null) {
        final attRes = await apiService.getCached(
          '/attendance/stats/${user!.id}',
          freshFor: const Duration(seconds: 60),
          forceRefresh: forceRefresh,
          onCacheHit: (cached) {
            if (mounted && cached is Map) {
              setState(() => _lateCount = cached['late'] ?? 0);
            }
          },
        );
        if (attRes.statusCode == 200) {
          final data = jsonDecode(attRes.body);
          _lateCount = data['late'] ?? 0;
        }
      }
    } catch (e) {
      print('Failed to load achievements data: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  int get _streakDays => (_attendancePoints['current_streak'] as num?)?.toInt() ?? 0;
  bool get _isLegendTier => _avgScore >= 90;
  String _tier(AppLocalizations l10n) => _isLegendTier ? l10n.studentDashLegendTier : (_avgScore >= 80 ? l10n.studentDashEliteTier : l10n.studentDashAspirantTier);

  List<_Badge> _badges(AppLocalizations l10n) => [
        _Badge(icon: Icons.workspace_premium, title: l10n.attendanceBadgeExcellent, description: l10n.achievementsBadgeExcellentAttendanceDesc, unlocked: _attendancePct >= 90),
        _Badge(icon: Icons.local_fire_department, title: l10n.achievementsBadgeStreakTitle(_streakDays), description: l10n.achievementsBadgeStreakDesc, unlocked: _streakDays >= 5),
        _Badge(icon: Icons.military_tech, title: l10n.attendanceBadgePunctuality, description: l10n.achievementsBadgePunctualityDesc, unlocked: _lateCount == 0),
        _Badge(icon: Icons.hotel, title: l10n.attendanceBadgePerfectMonth, description: l10n.achievementsBadgePerfectMonthDesc, unlocked: _attendancePct >= 99),
        _Badge(icon: Icons.star, title: l10n.achievementsBadgeTopPerformerTitle, description: l10n.achievementsBadgeTopPerformerDesc, unlocked: _avgScore >= 90),
        _Badge(icon: Icons.trending_up, title: l10n.achievementsBadgeConsistentTitle, description: l10n.achievementsBadgeConsistentDesc, unlocked: _avgScore >= 80),
        _Badge(icon: Icons.emoji_events, title: l10n.achievementsBadgeClassTopperTitle, description: l10n.achievementsBadgeClassTopperDesc, unlocked: _classRank == 1),
        _Badge(icon: Icons.diamond, title: l10n.achievementsBadgeLegendTitle, description: l10n.achievementsBadgeLegendDesc, unlocked: _isLegendTier),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = Provider.of<AuthProvider>(context).user;
    final badges = _badges(l10n);
    final unlockedCount = badges.where((b) => b.unlocked).length;

    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(l10n.achievementsCabinetTitle, style: GoogleFonts.inter(textStyle: const TextStyle(color: AppConstants.primary, fontWeight: FontWeight.bold, fontSize: 16))),
        actions: const [LanguageToggle()],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : RefreshIndicator(
              onRefresh: () => _fetchData(forceRefresh: true),
              color: AppConstants.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spaceLg),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppConstants.heroGradientStart, AppConstants.heroGradientEnd], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white.withOpacity(0.2),
                            backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                            child: user?.avatar == null ? Text(user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'S', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)) : null,
                          ),
                          const SizedBox(height: 10),
                          Text(user?.fullName ?? l10n.studentDashStudentFallback, style: GoogleFonts.inter(textStyle: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
                            child: Text(_tier(l10n), style: GoogleFonts.inter(textStyle: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800))),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _heroStat('$_totalPoints', l10n.achievementsPoints),
                              _heroStat('$_streakDays', l10n.studentDashDayStreak),
                              _heroStat('$unlockedCount/${badges.length}', l10n.achievementsBadges),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceLg),

                    Text(l10n.achievementsBadgeCabinetHeader, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppConstants.onSurface))),
                    const SizedBox(height: AppConstants.spaceSm),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppConstants.spaceSm,
                      crossAxisSpacing: AppConstants.spaceSm,
                      childAspectRatio: 0.95,
                      children: badges.map((b) => _badgeCard(b)).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.inter(textStyle: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
        Text(label, style: GoogleFonts.inter(textStyle: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 9.5, fontWeight: FontWeight.w700))),
      ],
    );
  }

  Widget _badgeCard(_Badge badge) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: badge.unlocked ? AppConstants.surfaceContainerLowest : AppConstants.outlineVariant.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: badge.unlocked ? AppConstants.amber.withOpacity(0.4) : AppConstants.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: badge.unlocked ? AppConstants.amber.withOpacity(0.15) : AppConstants.outlineVariant.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
            child: Icon(badge.unlocked ? badge.icon : Icons.lock_outline, size: 18, color: badge.unlocked ? AppConstants.amber : AppConstants.outline),
          ),
          const SizedBox(height: 8),
          Text(badge.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: badge.unlocked ? AppConstants.onSurface : AppConstants.outline))),
          const SizedBox(height: 3),
          Expanded(
            child: Text(badge.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant))),
          ),
        ],
      ),
    );
  }
}
