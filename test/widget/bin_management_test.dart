import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/bins/bin_management_screen.dart';
import 'package:ecosort_ai/services/bin_service.dart';

void main() {
  setUp(() {
    BinService.reset();
  });

  testWidgets('BinManagementScreen shows loading indicator, renders bins, and confirms emptying', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BinManagementScreen(),
      ),
    );

    // Initial loading indicator appears before data settles
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    // Verify summary counts and labels
    expect(find.text('Normal'), findsWidgets);
    expect(find.text('Almost Full'), findsWidgets);
    expect(find.text('Full'), findsWidgets);
    expect(find.text('Demonstration Bin Data'), findsOneWidget);

    // Verify bin titles
    expect(find.text('Metal Bin'), findsOneWidget);
    expect(find.text('Plastic Bin'), findsOneWidget);
    expect(find.text('Paper Bin'), findsOneWidget);
    expect(find.text('Organic Bin'), findsOneWidget);

    // Find and tap first "Mark as Emptied" button
    final markEmptiedButtons = find.widgetWithText(ElevatedButton, 'Mark as Emptied');
    expect(markEmptiedButtons, findsWidgets);

    await tester.ensureVisible(markEmptiedButtons.first);
    await tester.tap(markEmptiedButtons.first);
    await tester.pumpAndSettle();

    // Verify Confirmation Dialog
    expect(find.text('Confirm Bin Emptied'), findsOneWidget);
    expect(find.text('Confirm Empty'), findsOneWidget);

    // Confirm Emptying
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Empty'));
    await tester.pumpAndSettle();

    // Verify dialog dismissed and SnackBar shown
    expect(find.text('Confirm Bin Emptied'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('BinManagementScreen shows stale offline banner and disables write actions when offline', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BinManagementScreen(simulateOffline: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cached Bin Status (Offline)'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Mark as Emptied').first,
    );
    expect(button.onPressed, isNull);
  });
}
