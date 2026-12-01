import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/screens/auth/login_screen.dart';
import 'package:ecosort_ai/screens/main_navigation_screen.dart';
import 'package:ecosort_ai/services/auth_service.dart';

void main() {
  setUp(() {
    AuthService.resetTestState(authenticated: false);
  });

  testWidgets('Authentication Flow: Register -> Sign In -> Profile Logout', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    // 1. Navigate to Register screen
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsWidgets);

    // 2. Fill Registration Form
    final regFields = find.byType(TextFormField);
    await tester.enterText(regFields.at(0), 'Test Operator');
    await tester.enterText(regFields.at(1), 'operator1@ecosort.ai');
    await tester.enterText(regFields.at(2), 'password123');
    await tester.enterText(regFields.at(3), 'password123');

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.pumpAndSettle();

    // 3. Lands on MainNavigationScreen (Dashboard)
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(AuthService.isAuthenticated, isTrue);

    // 4. Navigate to Profile and log out
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final logoutBtn = find.text('Log Out');
    await tester.ensureVisible(logoutBtn);
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();

    expect(find.text('Confirm Logout'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Logout'));
    await tester.pumpAndSettle();

    // 5. Returned to LoginScreen
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(AuthService.isAuthenticated, isFalse);
  });
}
