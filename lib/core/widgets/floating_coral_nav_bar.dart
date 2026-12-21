import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Item descriptor for [FloatingCoralNavBar].
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final VoidCallback onTap;
  final int badgeCount;
}

/// Signature Stitch floating rounded coral-orange (`#FF7F45`) bottom nav pill.
class FloatingCoralNavBar extends StatelessWidget {
  const FloatingCoralNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activePillBg = isDark ? colors.background : colors.surfaceCard;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadii.full),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavPillTile(
                  item: items[i],
                  isActive: i == currentIndex,
                  activePillBg: activePillBg,
                  activeFg: colors.onSurface,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavPillTile extends StatelessWidget {
  const _NavPillTile({
    required this.item,
    required this.isActive,
    required this.activePillBg,
    required this.activeFg,
  });

  final FloatingNavItem item;
  final bool isActive;
  final Color activePillBg;
  final Color activeFg;

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? activeFg : AppColors.onPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.full),
        onTap: item.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isActive ? activePillBg : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.full),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: item.badgeCount > 0,
                backgroundColor: isActive
                    ? AppColors.primary
                    : AppColors.onPrimary,
                textColor: isActive ? AppColors.onPrimary : Colors.white,
                label: Text(
                  item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                  style: const TextStyle(fontSize: 10),
                ),
                child: Icon(
                  isActive ? item.activeIcon : item.icon,
                  size: 20,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: fg,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
