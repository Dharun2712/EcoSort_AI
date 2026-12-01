import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/core/theme/app_theme.dart';
import 'package:ecosort_ai/screens/dashboard/dashboard_screen.dart';
import 'package:ecosort_ai/screens/main_navigation_screen.dart';
import 'package:ecosort_ai/services/auth_service.dart';
import 'package:ecosort_ai/services/bin_service.dart';
import 'package:ecosort_ai/services/machine_service.dart';
import 'package:ecosort_ai/services/waste_service.dart';

void main() {
  setUp(() {
    AuthService.resetTestState(authenticated: true);
    BinService.reset();
    MachineService.resetTracking();
    WasteService.reset();
  });

  testWidgets('DashboardScreen shows loading indicator then renders demo data clearly labeled', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardScreen(),
      ),
    );

    // Loading state appears first
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    // Demo mode banner clearly labels sample preview data
    expect(find.text('Demo Mode · Sample Preview Data'), findsOneWidget);

    // Verify Machine Info
    expect(find.text('Machine ECO-001'), findsOneWidget);
    expect(find.text('College Campus · Block A'), findsOneWidget);

    // Verify Total Waste Hero Stat
    expect(find.text('1,428'), findsOneWidget);
    expect(find.text('Total Waste Items Collected'), findsOneWidget);

    // Verify 4 Category Cards
    expect(find.text('Plastic'), findsWidgets);
    expect(find.text('Metal'), findsWidgets);
    expect(find.text('Paper'), findsWidgets);
    expect(find.text('Organic'), findsWidgets);

    // Verify Quick Actions
    expect(find.text('Live Monitoring'), findsOneWidget);
    expect(find.text('Waste History'), findsOneWidget);
    expect(find.text('Bin Management'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Ask AI Assistant'), findsOneWidget);

    // Verify Recent Activity Events
    expect(find.text('Plastic Sorted'), findsOneWidget);
    expect(find.text('Metal Sorted'), findsOneWidget);
    expect(find.text('Organic Jam Retry'), findsOneWidget);
  });

  testWidgets('DashboardScreen displays error/stale banner with Retry action on failure', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardScreen(simulateError: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sync Issue · Showing Cached Data'), findsOneWidget);
    expect(find.text('Retry'), findsWidgets);
  });

  testWidgets('MainNavigationScreen bottom navigation switches tabs without exceptions', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Waste Items Collected'), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget); // Floating AI Assistant button on Home tab

    await tester.tap(find.text('Monitor'));
    await tester.pumpAndSettle();
    expect(find.text('Live Monitoring'), findsWidgets);
    expect(find.text('Ask AI'), findsNothing); // Hidden on other tabs

    await tester.tap(find.text('Waste'));
    await tester.pumpAndSettle();
    expect(find.text('Waste Management'), findsOneWidget);

    await tester.tap(find.text('Bins'));
    await tester.pumpAndSettle();
    expect(find.text('4 Collection Bins · ECO-001'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
  });

  testWidgets('Ask AI floating button renders as aligned pill above bottom nav with AppTheme', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MainNavigationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final fabFinder = find.byType(FloatingActionButton);
    expect(fabFinder, findsOneWidget);

    final fab = tester.widget<FloatingActionButton>(fabFinder);
    expect(fab.shape, isA<StadiumBorder>());

    final fabRect = tester.getRect(fabFinder);
    final navRect = tester.getRect(find.byType(NavigationBar));
    expect(fabRect.width, greaterThan(fabRect.height));
    expect(fabRect.bottom, lessThan(navRect.top));
    expect(fabRect.right, equals(800.0 - 16.0));
  });
}
