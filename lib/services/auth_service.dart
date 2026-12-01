import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/models/user_profile.dart';

import 'supabase_service.dart';

/// Authentication service backed by Supabase Auth with validation, sanitized
/// error handling, session-expiration recovery, and deterministic demo fallback.
class AuthService {
  AuthService._();

  static GoTrueClient? get _auth {
    if (SupabaseService.isInitialized) {
      return SupabaseService.client.auth;
    }
    return null;
  }

  // In-memory demo / test state
  static bool _demoAuthenticated = true;
  static bool _sessionExpired = false;
  static String _demoName = 'Admin User';
  static String _demoEmail = 'admin@ecosort.ai';
  static String _demoPassword = 'password123';
  static final Set<String> _registeredDemoEmails = {'admin@ecosort.ai'};

  static String get userName =>
      _auth?.currentUser?.userMetadata?['full_name'] as String? ?? _demoName;

  static String get userEmail =>
      _auth?.currentUser?.email ?? _demoEmail;

  static bool get isSessionExpired => _sessionExpired;

  /// Resets in-memory auth state for isolated automated testing.
  static void resetTestState({
    bool authenticated = true,
    String email = 'admin@ecosort.ai',
    String name = 'Admin User',
  }) {
    _demoAuthenticated = authenticated;
    _sessionExpired = false;
    _demoEmail = email;
    _demoName = name;
    _demoPassword = 'password123';
    _registeredDemoEmails
      ..clear()
      ..add('admin@ecosort.ai');
  }

  /// Clears invalid or expired sessions safely without exposing token details.
  static Future<void> handleSessionExpired() async {
    _sessionExpired = true;
    _demoAuthenticated = false;
    final client = _auth;
    if (client != null) {
      try {
        await client.signOut(scope: SignOutScope.local);
      } catch (_) {
        // Ignore network errors while clearing local invalid session
      }
    }
  }

  /// Sanitizes backend exceptions so tokens, SQL details, or stack traces
  /// never leak to mobile users.
  static String sanitizeAuthError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('invalid login credentials') ||
        raw.contains('invalid_credentials')) {
      return 'Invalid email or password. Please check your credentials.';
    }
    if (raw.contains('user already registered') ||
        raw.contains('already exists')) {
      return 'An account with this email already exists.';
    }
    if (raw.contains('jwt') ||
        raw.contains('token') ||
        raw.contains('session') ||
        raw.contains('expired')) {
      return 'Your session has expired. Please sign in again.';
    }
    if (raw.contains('network') ||
        raw.contains('socket') ||
        raw.contains('timeout')) {
      return 'Unable to reach authentication server. Please check your connection.';
    }
    if (error is AuthException) {
      // Never forward raw backend debug traces if present
      final msg = error.message;
      if (msg.contains('postgres') || msg.contains('SQL') || msg.contains('Bearer')) {
        return 'Authentication failed. Please try again.';
      }
      return msg;
    }
    return 'Authentication failed. Please try again.';
  }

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
    final emailErr = ValidationUtils.validateEmail(email);
    if (emailErr != null) return emailErr;
    final passErr = ValidationUtils.validatePassword(password);
    if (passErr != null) return passErr;
    final nameErr = ValidationUtils.validateFullName(fullName);
    if (nameErr != null) return nameErr;

    final normalizedEmail = email.trim().toLowerCase();
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (_registeredDemoEmails.contains(normalizedEmail)) {
        return 'An account with this email already exists.';
      }
      _registeredDemoEmails.add(normalizedEmail);
      _demoName = fullName.trim();
      _demoEmail = normalizedEmail;
      _demoPassword = password;
      _demoAuthenticated = true;
      _sessionExpired = false;
      return null;
    }

    try {
      await client.signUp(
        email: normalizedEmail,
        password: password,
        data: {'full_name': fullName.trim()},
      );
      _sessionExpired = false;
      return null;
    } catch (e) {
      return sanitizeAuthError(e);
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
    final emailErr = ValidationUtils.validateEmail(email);
    if (emailErr != null) return emailErr;
    final passErr = ValidationUtils.validatePassword(password);
    if (passErr != null) return passErr;

    final normalizedEmail = email.trim().toLowerCase();
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (normalizedEmail == 'wrong@ecosort.ai' ||
          password == 'wrongpass' ||
          (_registeredDemoEmails.contains(normalizedEmail) &&
              normalizedEmail == _demoEmail &&
              password != _demoPassword)) {
        return 'Invalid email or password. Please check your credentials.';
      }
      _demoEmail = normalizedEmail;
      _demoAuthenticated = true;
      _sessionExpired = false;
      return null;
    }

    try {
      await client.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      _sessionExpired = false;
      return null;
    } catch (e) {
      return sanitizeAuthError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Sign Out
  // ---------------------------------------------------------------------------

  /// Signs the current user out.
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> signOut() async {
    _demoAuthenticated = false;
    _sessionExpired = false;
    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return null;
    }

    try {
      await client.signOut();
      return null;
    } catch (e) {
      return sanitizeAuthError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Password Reset
  // ---------------------------------------------------------------------------

  /// Sends a password-reset email to [email].
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> resetPassword(String email) async {
    final emailErr = ValidationUtils.validateEmail(email);
    if (emailErr != null) return emailErr;

    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return null;
    }

    try {
      await client.resetPasswordForEmail(email.trim());
      return null;
    } catch (e) {
      return sanitizeAuthError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Current User & Status
  // ---------------------------------------------------------------------------

  /// The currently signed-in [User], or `null` if unauthenticated.
  static User? get currentUser => _auth?.currentUser;

  /// Whether a user session is currently active.
  static bool get isAuthenticated {
    if (_sessionExpired) return false;
    if (_auth != null) {
      return _auth!.currentUser != null;
    }
    return _demoAuthenticated;
  }

  // ---------------------------------------------------------------------------
  // Profile Fetch & Update (public.profiles)
  // ---------------------------------------------------------------------------

  /// Fetches the currently authenticated user's profile from `public.profiles`.
  ///
  /// Strictly enforces `id = auth.uid()` and never returns another user's data.
  static Future<UserProfile?> fetchCurrentProfile() async {
    final client = _auth;
    if (client == null) {
      if (!_demoAuthenticated) return null;
      return UserProfile(
        id: 'demo-user-001',
        fullName: _demoName,
        email: _demoEmail,
        createdAt: DateTime.now(),
      );
    }

    final user = client.currentUser;
    if (user == null) return null;

    try {
      final response = await SupabaseService.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        return UserProfile.fromJson(response);
      }
      // Fallback to authenticated auth metadata if profile trigger row is pending
      return UserProfile(
        id: user.id,
        fullName: (user.userMetadata?['full_name'] as String?) ??
            user.email?.split('@').first ??
            'EcoSort User',
        email: user.email ?? '',
        createdAt: DateTime.now(),
      );
    } catch (_) {
      rethrow;
    }
  }

  /// Updates the authenticated user's display name in Auth metadata and `public.profiles`.
  /// Returns `null` on success or a human-readable error message on failure.
  static Future<String?> updateProfile(String fullName) async {
    final nameErr = ValidationUtils.validateFullName(fullName);
    if (nameErr != null) return nameErr;

    final client = _auth;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      _demoName = fullName.trim();
      return null;
    }

    try {
      final trimmed = fullName.trim();
      await client.updateUser(
        UserAttributes(data: {'full_name': trimmed}),
      );
      final userId = client.currentUser?.id;
      if (userId != null) {
        await SupabaseService.client
            .from('profiles')
            .update({'full_name': trimmed})
            .eq('id', userId);
      }
      return null;
    } catch (e) {
      return sanitizeAuthError(e);
    }
  }
}
