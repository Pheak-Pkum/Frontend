import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../progress/presentation/widgets/content_width.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';

/// The bottom navigation for Home, Level and Profile: a white bar
/// with rounded top corners, a soft shadow and a pill behind the selected tab.
///
/// Each tab is its own page (and its own route), and every page shows this bar
/// with its own tab selected. Tapping another tab opens that page; pass
/// [onSelect] to handle taps differently.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.currentIndex, this.onSelect});

  final int currentIndex;
  final ValueChanged<int>? onSelect;

  /// The route of each tab, in tab order.
  static const List<String> tabRoutes = [
    RouteNames.home,
    RouteNames.levels,
    RouteNames.profile,
  ];

  /// Opens the page of tab [index] in place of the current page.
  void _open(BuildContext context, int index) {
    if (index == currentIndex) return;
    Navigator.of(context).pushReplacementNamed(tabRoutes[index]);
  }

  /// (icon, selected icon, name) for each tab, in order. The name is not
  /// shown: it is the tooltip and what screen readers say.
  static const List<(IconData, IconData, String)> _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Level'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  static const BorderRadius _corners = BorderRadius.vertical(
    top: Radius.circular(24),
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: _corners,
        boxShadow: softShadow(opacity: 0.08, blur: 24, y: -6),
      ),
      child: ClipRRect(
        borderRadius: _corners,
        // On wide screens the tabs stay under the page's content column.
        // heightFactor keeps the bar as tall as its tabs, not the whole slot.
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ContentWidth.pageWidth),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 68,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                shadowColor: Colors.transparent,
                elevation: 0,
                indicatorColor: AppTheme.primaryLight,
                indicatorShape: const StadiumBorder(),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return khmerText(
                    12,
                    weight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppTheme.primary : AppTheme.textSecondary,
                  );
                }),
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    size: 24,
                    color: selected ? AppTheme.primary : AppTheme.textSecondary,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: currentIndex,
                onDestinationSelected:
                    onSelect ?? (index) => _open(context, index),
                destinations: [
                  for (final (icon, selectedIcon, label) in _tabs)
                    NavigationDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selectedIcon),
                      label: label,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
