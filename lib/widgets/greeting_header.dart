import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/cache_service.dart';
import 'launch_logo_overlay.dart';

class GreetingHeader extends StatelessWidget {
  final String name;
  final String roleLabel;
  final String? avatarUrl;
  final String? orgName;
  final String? orgLogoUrl;
  final int unreadCount;
  final VoidCallback? onBellTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onSwitchProfile;
  final VoidCallback? onMenuTap;
  // Lets callers repurpose the secondary header button (default: switch-profile
  // "swap" icon) for a different action/icon, e.g. teacher's dashboard points
  // it at Settings instead, since account switching already lives there.
  final IconData switchProfileIcon;

  const GreetingHeader({
    Key? key,
    required this.name,
    required this.roleLabel,
    this.avatarUrl,
    this.orgName,
    this.orgLogoUrl,
    this.unreadCount = 0,
    this.onBellTap,
    this.onAvatarTap,
    this.onSwitchProfile,
    this.onMenuTap,
    this.switchProfileIcon = Icons.swap_horiz_rounded,
  }) : super(key: key);

  String _greeting(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return l10n?.greetingMorning ?? 'Good Morning';
    if (hour >= 12 && hour < 18) return l10n?.greetingAfternoon ?? 'Good Afternoon';
    return l10n?.greetingEvening ?? 'Good Evening';
  }

  ImageProvider? _avatarImageProvider(String? url) {
    if (url == null || url.isEmpty) return null;
    final cached = CacheService.getJson(LaunchLogoOverlay.logoCacheKey(url));
    if (cached is String && cached.isNotEmpty) {
      try {
        final Uint8List bytes = base64Decode(cached);
        return MemoryImage(bytes);
      } catch (_) {}
    }
    return NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final effectiveAvatar = (avatarUrl != null && avatarUrl!.isNotEmpty)
        ? avatarUrl
        : (orgLogoUrl != null && orgLogoUrl!.isNotEmpty ? orgLogoUrl : null);
    final avatarProvider = _avatarImageProvider(effectiveAvatar);
    final greetingText = _greeting(context);
    final subtitleText = (orgName != null && orgName!.isNotEmpty)
        ? '$greetingText • $orgName ($roleLabel)'
        : '$greetingText • $roleLabel';

    return Row(
      children: [
        GestureDetector(
          onTap: onAvatarTap,
          child: CircleAvatar(
            key: LaunchLogoOverlay.isActive ? LaunchLogoOverlay.targetKey : null,
            radius: 24,
            backgroundColor: AppConstants.primary.withOpacity(0.1),
            backgroundImage: avatarProvider,
            child: avatarProvider == null
                ? Text(
                    initial,
                    style: const TextStyle(
                      color: AppConstants.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(width: AppConstants.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppConstants.onSurface,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(height: 1.0),
              Text(
                subtitleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppConstants.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onSwitchProfile != null) ...[
          GestureDetector(
            onTap: onSwitchProfile,
            child: Container(
              width: 44,
              height: 44,
              margin: const EdgeInsets.only(right: AppConstants.spaceSm),
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                shape: BoxShape.circle,
                border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(switchProfileIcon, color: AppConstants.primary, size: 22),
            ),
          ),
        ],
        GestureDetector(
          onTap: onBellTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppConstants.surfaceContainerLowest,
              shape: BoxShape.circle,
              border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_rounded, color: AppConstants.primary, size: 22),
                if (unreadCount > 0)
                  Positioned(
                    top: 8,
                    right: 9,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppConstants.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppConstants.surfaceContainerLowest, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (onMenuTap != null) ...[
          const SizedBox(width: AppConstants.spaceSm),
          GestureDetector(
            onTap: onMenuTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                shape: BoxShape.circle,
                border: Border.all(color: AppConstants.outlineVariant.withOpacity(0.4)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.menu_rounded, color: AppConstants.primary, size: 22),
            ),
          ),
        ],
      ],
    );
  }
}
