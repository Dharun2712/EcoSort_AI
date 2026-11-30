import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/main.dart';

void main() {
  testWidgets('EcoSortApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EcoSortApp());

    // Verify EcoSort AI branding is rendered on splash screen
    expect(find.text('EcoSort AI'), findsOneWidget);

    // Advance clock past the splash timer
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
