import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/services/auth_service.dart';

void main() {
  setUp(() {
    AuthService.resetTestState(authenticated: false);
  });

  group('AuthService Unit Tests', () {
    test('registration validates invalid/empty email, weak password, and blank name', () async {
      expect(
        await AuthService.signUp(email: '', password: 'password123', fullName: 'Alex'),
        isNotNull,
      );
      expect(
        await AuthService.signUp(email: 'bad-email', password: 'password123', fullName: 'Alex'),
        isNotNull,
      );
      expect(
        await AuthService.signUp(email: 'alex@ecosort.ai', password: '123', fullName: 'Alex'),
        isNotNull,
      );
      expect(
        await AuthService.signUp(email: 'alex@ecosort.ai', password: 'password123', fullName: ''),
        isNotNull,
      );
    });

    test('successful registration creates session and duplicate registration fails', () async {
      final first = await AuthService.signUp(
        email: 'newuser@ecosort.ai',
        password: 'password123',
        fullName: 'New User',
      );
      expect(first, isNull);
      expect(AuthService.isAuthenticated, isTrue);
      expect(AuthService.userName, equals('New User'));

      final duplicate = await AuthService.signUp(
        email: 'newuser@ecosort.ai',
        password: 'password123',
        fullName: 'New User',
      );
      expect(duplicate, contains('already exists'));
    });

    test('login fails on incorrect credentials or empty fields', () async {
      expect(await AuthService.signIn(email: '', password: 'password123'), isNotNull);
      expect(await AuthService.signIn(email: 'admin@ecosort.ai', password: ''), isNotNull);

      final wrong = await AuthService.signIn(
        email: 'wrong@ecosort.ai',
        password: 'wrongpassword',
      );
      expect(wrong, contains('Invalid email or password'));
      expect(AuthService.isAuthenticated, isFalse);
    });

    test('successful login authenticates user', () async {
      final error = await AuthService.signIn(
        email: 'admin@ecosort.ai',
        password: 'password123',
      );
      expect(error, isNull);
      expect(AuthService.isAuthenticated, isTrue);
      expect(AuthService.userEmail, equals('admin@ecosort.ai'));
    });

    test('session expiration clears authentication safely', () async {
      await AuthService.signIn(email: 'admin@ecosort.ai', password: 'password123');
      expect(AuthService.isAuthenticated, isTrue);

      await AuthService.handleSessionExpired();
      expect(AuthService.isSessionExpired, isTrue);
      expect(AuthService.isAuthenticated, isFalse);
    });

    test('logout clears active session', () async {
      await AuthService.signIn(email: 'admin@ecosort.ai', password: 'password123');
      final error = await AuthService.signOut();
      expect(error, isNull);
      expect(AuthService.isAuthenticated, isFalse);
    });

    test('error sanitization hides tokens and internal SQL traces', () {
      expect(
        AuthService.sanitizeAuthError(Exception('JWT Bearer secret_token_123 expired')),
        equals('Your session has expired. Please sign in again.'),
      );
      expect(
        AuthService.sanitizeAuthError(Exception('postgres relation auth.users failed')),
        equals('Authentication failed. Please try again.'),
      );
    });
  });
}
