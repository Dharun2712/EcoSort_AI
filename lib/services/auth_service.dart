import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

/// Authentication service backed by Supabase Auth with fallback demo capability
/// for testing when Supabase credentials have not yet been configured.
class AuthService {
  AuthService._();

  static GoTrueClient? get _auth {
    if (SupabaseService.isInitialized) {
      return SupabaseService.client.auth;
    }
    return null;
  }

  // In-memory demo auth state for testing prior to Supabase configuration
  static bool _demoAuthenticated = true;
  static String _demoName = 'Admin User';
  static String _demoEmail = 'admin@ecosort.ai';

  static String get userName =>
      _auth?.currentUser?.userMetadata?['full_name'] as String? ?? _demoName;

  static String get userEmail =>
      _auth?.currentUser?.email ?? _demoEmail;

  // ---------------------------------------------------------------------------
  // Sign Up
  // ---------------------------------------------------------------------------

  /// Creates a new account with the given [email], [password] and [fullName].
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _demoName = fullName;
      _demoEmail = email;
      _demoAuthenticated = true;
      return null;
    }

    try {
      await client.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName},
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ---------------------------------------------------------------------------
  // Sign In
  // ---------------------------------------------------------------------------

  /// Signs in with [email] and [password].
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _demoEmail = email;
      _demoAuthenticated = true;
      return null;
    }

    try {
      await client.signInWithPassword(email: email, password: password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ---------------------------------------------------------------------------
  // Sign Out
  // ---------------------------------------------------------------------------

  /// Signs the current user out.
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> signOut() async {
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      _demoAuthenticated = false;
      return null;
    }

    try {
      await client.signOut();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ---------------------------------------------------------------------------
  // Password Reset
  // ---------------------------------------------------------------------------

  /// Sends a password-reset email to [email].
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> resetPassword(String email) async {
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return null;
    }

    try {
      await client.resetPasswordForEmail(email);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ---------------------------------------------------------------------------
  // Current User & Status
  // ---------------------------------------------------------------------------

  /// The currently signed-in [User], or `null` if unauthenticated.
  static User? get currentUser => _auth?.currentUser;

  /// Whether a user session is currently active.
  static bool get isAuthenticated {
    if (_auth != null) {
      return _auth!.currentUser != null;
    }
    return _demoAuthenticated;
  }

  // ---------------------------------------------------------------------------
  // Profile Update
  // ---------------------------------------------------------------------------

  /// Updates the authenticated user's display name to [fullName].
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> updateProfile(String fullName) async {
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      _demoName = fullName;
      return null;
    }

    try {
      await client.updateUser(
        UserAttributes(data: {'full_name': fullName}),
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'An unexpected error occurred. Please try again.';
    }
  }
}
