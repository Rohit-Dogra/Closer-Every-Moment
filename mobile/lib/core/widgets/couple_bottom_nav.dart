import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CoupleNavItem {
  const CoupleNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.shortLabel,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String shortLabel;
}

/// Scrollable bottom bar — avoids cramped labels when many tabs on narrow phones.
class CoupleBottomNav extends StatelessWidget {
  const CoupleBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<CoupleNavItem> items;

  static const defaultItems = [
    CoupleNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
      shortLabel: 'Home',
    ),
    CoupleNavItem(
      icon: Icons.favorite_border,
      selectedIcon: Icons.favorite_rounded,
      label: 'Partner',
      shortLabel: 'Love',
    ),
    CoupleNavItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: 'Finance',
      shortLabel: 'Money',
    ),
    CoupleNavItem(
      icon: Icons.flight_takeoff_outlined,
      selectedIcon: Icons.flight_takeoff,
      label: 'Travel',
      shortLabel: 'Trip',
    ),
    CoupleNavItem(
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome,
      label: 'AI',
      shortLabel: 'AI',
    ),
    CoupleNavItem(
      icon: Icons.photo_library_outlined,
      selectedIcon: Icons.photo_library_rounded,
      label: 'Memories',
      shortLabel: 'Pics',
    ),
    CoupleNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
      shortLabel: 'More',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final compact = MediaQuery.sizeOf(context).width < 400;
    final barColor = isDark ? AppColors.cardDark.withValues(alpha: 0.92) : Colors.white.withValues(alpha: 0.94);

    return Material(
      elevation: 12,
      shadowColor: AppColors.coral.withValues(alpha: 0.12),
      color: barColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: compact ? 68 : 72,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final selected = index == selectedIndex;
              final label = compact ? item.shortLabel : item.label;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  onTap: () => onSelected(index),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: compact ? 52 : 58,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.peach.withValues(alpha: isDark ? 0.35 : 0.45)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: compact ? 22 : 24,
                          color: selected
                              ? AppColors.coral
                              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: compact ? 9.5 : 10.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                            height: 1.1,
                            color: selected
                                ? (isDark ? Colors.white : AppColors.charcoal)
                                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
