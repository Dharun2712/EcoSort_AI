import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/waste/waste_management_screen.dart';

void main() {
  testWidgets('WasteManagementScreen renders categories, filters by search and chips, and shows empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WasteManagementScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify 4 categories present
    expect(find.text('Metal'), findsWidgets);
    expect(find.text('Plastic'), findsWidgets);
    expect(find.text('Paper'), findsWidgets);
    expect(find.text('Organic'), findsWidgets);

    // Filter by category chip "Metal"
    await tester.tap(find.text('Metal').first);
    await tester.pumpAndSettle();
    expect(find.text('Inductive proximity sorted'), findsOneWidget);
    expect(find.text('Dry cellulose sorted'), findsNothing);

    // Reset chip to "All"
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();

    // Filter by search query "plastic"
    final searchInput = find.byType(TextField);
    await tester.enterText(searchInput, 'plastic');
    await tester.pumpAndSettle();

    expect(find.text('Colour & dry sensor sorted'), findsOneWidget);
    expect(find.text('Inductive proximity sorted'), findsNothing);

    // Empty state on unmatched query
    await tester.enterText(searchInput, 'glass');
    await tester.pumpAndSettle();
    expect(find.text('No waste categories match your search.'), findsOneWidget);

    // Clear search
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('Inductive proximity sorted'), findsOneWidget);
  });

  testWidgets('WasteManagementScreen opens transaction history modal', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WasteManagementScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final historyText = find.text('View Waste Transaction History');
    await tester.ensureVisible(historyText);
    await tester.tap(historyText);
    await tester.pumpAndSettle();

    // Verify modal content
    expect(find.text('Waste Transaction History'), findsOneWidget);
    expect(find.text('PET Water Bottle'), findsOneWidget);

    // Dismiss modal
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Waste Transaction History'), findsNothing);
  });
}
