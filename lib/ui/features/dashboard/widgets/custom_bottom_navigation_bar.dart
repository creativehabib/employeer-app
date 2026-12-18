import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  const CustomBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.isAdmin,
    required this.lang,
    required this.preset,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final bool isAdmin;
  final LanguageController lang;
  final AppColorPreset preset;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.tokens;
    final indicatorColor = isDark
        ? preset.primary.withValues(alpha: 0.25)
        : tokens.softTint;
    final selectedColor = isDark ? tokens.primary : tokens.deep;
    final unselectedColor = tokens.textSecondary;

    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.space_dashboard_outlined),
        selectedIcon: const Icon(Icons.space_dashboard_rounded),
        label: lang.tr('Dashboard', 'ড্যাশবোর্ড'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.receipt_long_outlined),
        selectedIcon: const Icon(Icons.receipt_long_rounded),
        label: lang.tr('Payslip', 'পে-স্লিপ'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.event_available_outlined),
        selectedIcon: const Icon(Icons.event_available_rounded),
        label: lang.tr('Leaves', 'ছুটি'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.auto_awesome_mosaic_outlined),
        selectedIcon: const Icon(Icons.auto_awesome_mosaic_rounded),
        label: lang.tr('Tools', 'টুলস'),
      ),
      if (isAdmin)
        NavigationDestination(
          icon: const Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: const Icon(Icons.admin_panel_settings_rounded),
          label: lang.tr('Admin', 'অ্যাডমিন'),
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.38)
                    : tokens.deep.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: 68,
              elevation: 0,
              backgroundColor: Colors.transparent,
              indicatorColor: indicatorColor,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: selected ? 23 : 21,
                  color: selected ? selectedColor : unselectedColor,
                );
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? selectedColor : unselectedColor,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: selectedIndex,
              animationDuration: const Duration(milliseconds: 280),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: onDestinationSelected,
              destinations: destinations,
            ),
          ),
        ),
      ),
    );
  }
}
