import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/analytics/analytics_screen.dart';

void main() {
  testWidgets('AnalyticsScreen renders charts, updates KPIs on tab switch, and opens exports dialog', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AnalyticsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title & Default KPI (This Week)
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('633'), findsOneWidget);
    expect(find.text('96.4%'), findsOneWidget);

    // Switch tab to "Today"
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(find.text('112'), findsOneWidget);
    expect(find.text('97.3%'), findsOneWidget);

    // Switch tab to "Month"
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();

    expect(find.text('1,428'), findsOneWidget);
    expect(find.text('95.8%'), findsOneWidget);

    // Verify Donut Chart Legend
    expect(find.text('33.8%'), findsOneWidget); // Plastic
    expect(find.text('27.4%'), findsOneWidget); // Paper
    expect(find.text('20.3%'), findsOneWidget); // Organic
    expect(find.text('18.5%'), findsOneWidget); // Metal

    // Scroll to and tap Export Reports CTA
    final exportText = find.text('Open Reports & Exports');
    await tester.ensureVisible(exportText);
    await tester.tap(exportText);
    await tester.pumpAndSettle();

    expect(find.text('Reports & Exports'), findsOneWidget);
    expect(find.text('Export CSV Telemetry'), findsOneWidget);

    // Dismiss
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Reports & Exports'), findsNothing);
  });
}
