import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/monitoring/live_monitoring_screen.dart';

void main() {
  testWidgets('LiveMonitoringScreen renders machine subsystems and opens sensor modal', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LiveMonitoringScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title & Subtitle
    expect(find.text('Live Monitoring'), findsOneWidget);
    expect(find.text('ECO-001'), findsOneWidget);
    expect(find.text('PET Water Bottle'), findsOneWidget);
    expect(find.text('Sorted to Bin #2'), findsOneWidget);

    // Verify Subsystems
    expect(find.text('Conveyor Belt'), findsOneWidget);
    expect(find.text('Sensor Array'), findsOneWidget);
    expect(find.text('Sorting Mechanism'), findsOneWidget);

    // Scroll to and tap View Individual Sensor Readings button
    final sensorButtonText = find.text('View Individual Sensor Readings');
    await tester.ensureVisible(sensorButtonText);
    await tester.tap(sensorButtonText);
    await tester.pumpAndSettle();

    // Verify modal bottom sheet content
    expect(find.text('Individual Sensor Telemetry'), findsOneWidget);
    expect(find.text('Inductive Proximity Sensor'), findsOneWidget);
    expect(find.text('Capacitive Moisture Sensor'), findsOneWidget);
    expect(find.text('TCS3200 RGB Colour Sensor'), findsOneWidget);

    // Dismiss modal
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Individual Sensor Telemetry'), findsNothing);
  });

  testWidgets('LiveMonitoringScreen displays offline indicator when machine is offline', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LiveMonitoringScreen(initialConnectionStatus: 'offline'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Machine Offline'), findsOneWidget);
    expect(find.textContaining('heartbeat missed'), findsOneWidget);
  });
}
