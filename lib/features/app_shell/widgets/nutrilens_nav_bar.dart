import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Floating bottom navigation: feed, my meals, products, trends, profile.
class NutriLensNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final String feedLabel;
  final String mealsLabel;
  final String productsLabel;
  final String trendsLabel;
  final String profileLabel;

  const NutriLensNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.feedLabel,
    required this.mealsLabel,
    required this.productsLabel,
    required this.trendsLabel,
    required this.profileLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 80,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // The bar floats clear of the screen edges instead of sitting
            // welded to them: it is what turns the chrome from a system
            // fixture into a soft object the content scrolls underneath.
            // A hairline border is deliberately absent — the shadow does the
            // separating, and a border on top of it reads as a seam.
            Positioned(
              left: 12,
              right: 12,
              bottom: 8,
              top: 8,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.cozy.floating,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: colors.textPrimary.withValues(alpha: 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                // Clip + transparent Material so a tab's ripple is both
                // visible (the bar's own fill is opaque and would otherwise
                // hide it) and contained by the rounded corners.
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SideTab(
                          icon: Icons.view_agenda_outlined,
                          selectedIcon: Icons.view_agenda,
                          label: feedLabel,
                          selected: currentIndex == 0,
                          onTap: () => onTap(0),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.restaurant_menu_outlined,
                          selectedIcon: Icons.restaurant_menu,
                          label: mealsLabel,
                          selected: currentIndex == 1,
                          onTap: () => onTap(1),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.inventory_2_outlined,
                          selectedIcon: Icons.inventory_2,
                          label: productsLabel,
                          selected: currentIndex == 2,
                          onTap: () => onTap(2),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.bar_chart_outlined,
                          selectedIcon: Icons.bar_chart,
                          label: trendsLabel,
                          selected: currentIndex == 3,
                          onTap: () => onTap(3),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.person_outline,
                          selectedIcon: Icons.person,
                          label: profileLabel,
                          selected: currentIndex == 4,
                          onTap: () => onTap(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideTab extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SideTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.primary : colors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  fontFamilyFallback: const ['Roboto', 'sans-serif'],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
