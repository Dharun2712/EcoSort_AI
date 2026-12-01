import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/main_navigation_screen.dart';
import 'package:ecosort_ai/services/bin_service.dart';

void main() {
  setUp(() {
    BinService.reset();
  });

  testWidgets('Waste Management & Bin Reset Flow across bottom navigation tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));
    await tester.pumpAndSettle();

    // 1. Start on Dashboard
    expect(find.text('Total Waste Items Collected'), findsOneWidget);

    // 2. Go to Waste Management and inspect category details
    await tester.tap(find.text('Waste'));
    await tester.pumpAndSettle();
    expect(find.text('Waste Management'), findsOneWidget);

    await tester.tap(find.text('Inductive proximity sorted'));
    await tester.pumpAndSettle();
    expect(find.text('Metal Details'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // 3. Go to Bin Management and empty Organic Bin (94% -> 0%)
    await tester.tap(find.text('Bins'));
    await tester.pumpAndSettle();
    expect(find.text('94%'), findsOneWidget);

    final emptyButtons = find.widgetWithText(ElevatedButton, 'Mark as Emptied');
    await tester.ensureVisible(emptyButtons.last);
    await tester.tap(emptyButtons.last);
    await tester.pumpAndSettle();

    expect(find.text('Confirm Bin Emptied'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Empty'));
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
  });
}
