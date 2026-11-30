import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.outlineVariant,
            width: 1,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: AppColors.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: AppColors.onSurfaceVariant),
            selectedIcon: Icon(Icons.home, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined, color: AppColors.onSurfaceVariant),
            selectedIcon: Icon(Icons.monitor_heart, color: AppColors.primary),
            label: 'Monitor',
          ),
          NavigationDestination(
            icon: Icon(Icons.recycling_outlined, color: AppColors.onSurfaceVariant),
            selectedIcon: Icon(Icons.recycling, color: AppColors.primary),
            label: 'Waste',
          ),
          NavigationDestination(
            icon: Icon(Icons.delete_outline, color: AppColors.onSurfaceVariant),
            selectedIcon: Icon(Icons.delete, color: AppColors.primary),
            label: 'Bins',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: AppColors.onSurfaceVariant),
            selectedIcon: Icon(Icons.person, color: AppColors.primary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
