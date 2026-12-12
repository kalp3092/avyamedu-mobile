import 'package:flutter/material.dart';
import '../constants.dart';

class NavItemData {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const NavItemData({required this.icon, required this.label, required this.onTap, this.onLongPress});
}

class CenterActionData {
  final IconData icon;
  final VoidCallback onTap;

  const CenterActionData({required this.icon, required this.onTap});
}

// Floating rounded bottom nav bar with an optional raised circular
// center action button, matching the design reference's home/calendar/task bar.
class AppBottomNav extends StatelessWidget {
  final List<NavItemData> items;
  final int currentIndex;
  final CenterActionData? centerAction;

  const AppBottomNav({
    Key? key,
    required this.items,
    required this.currentIndex,
    this.centerAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hasCenter = centerAction != null;
    final leftItems = hasCenter ? items.sublist(0, (items.length / 2).ceil()) : items;
    final rightItems = hasCenter ? items.sublist((items.length / 2).ceil()) : <NavItemData>[];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppConstants.spaceMd, 0, AppConstants.spaceMd, AppConstants.spaceSm),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              height: 66,
              decoration: BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ...leftItems.asMap().entries.map((e) => _NavIcon(
                        data: e.value,
                        isActive: currentIndex == e.key,
                      )),
                  if (hasCenter) const SizedBox(width: 56),
                  ...rightItems.asMap().entries.map((e) => _NavIcon(
                        data: e.value,
                        isActive: currentIndex == e.key + leftItems.length,
                      )),
                ],
              ),
            ),
            if (hasCenter)
              Positioned(
                top: -14,
                child: GestureDetector(
                  onTap: centerAction!.onTap,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppConstants.ink,
                      boxShadow: [
                        BoxShadow(
                          color: AppConstants.ink.withOpacity(0.3),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                      border: Border.all(color: AppConstants.background, width: 5),
                    ),
                    child: Icon(centerAction!.icon, color: Colors.white, size: 31),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final NavItemData data;
  final bool isActive;

  const _NavIcon({Key? key, required this.data, required this.isActive}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: data.onTap,
      onLongPress: data.onLongPress,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isActive ? AppConstants.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
        ),
        child: Icon(
          data.icon,
          size: 20,
          color: isActive ? Colors.white : AppConstants.outline,
        ),
      ),
    );
  }
}
