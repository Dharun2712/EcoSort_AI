import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/screens/ai_assistant/ai_assistant_screen.dart';
import 'package:ecosort_ai/screens/bins/bin_management_screen.dart';
import 'package:ecosort_ai/screens/dashboard/dashboard_screen.dart';
import 'package:ecosort_ai/screens/monitoring/live_monitoring_screen.dart';
import 'package:ecosort_ai/screens/profile/profile_screen.dart';
import 'package:ecosort_ai/screens/waste/waste_management_screen.dart';
import 'package:ecosort_ai/widgets/app_bottom_navigation.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabTapped(int index) {
    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardScreen(onNavigateTab: _onTabTapped),
          const LiveMonitoringScreen(),
          const WasteManagementScreen(),
          const BinManagementScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: _currentIndex == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: FloatingActionButton.extended(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AiAssistantScreen(),
                    ),
                  );
                },
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                elevation: 4,
                shape: const StadiumBorder(),
                extendedPadding: const EdgeInsets.symmetric(horizontal: 18),
                extendedIconLabelSpacing: 8,
                icon: const Icon(Icons.smart_toy_outlined, size: 20),
                label: const Text(
                  'Ask AI',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
