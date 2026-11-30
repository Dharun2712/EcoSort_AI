import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin wrapper around the Supabase SDK.
///
/// Call [initialize] once during app startup. After that, access the
/// authenticated client via [client].
class SupabaseService {
  SupabaseService._();

  /// Returns the global [SupabaseClient] instance.
  static SupabaseClient get client => Supabase.instance.client;

  /// Initialises the Supabase SDK with the provided project [url] and
  /// [anonKey]. Must be called exactly once before accessing [client].
  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    // ignore: deprecated_member_use
    await Supabase.initialize(url: url, anonKey: anonKey);
  }

  /// Whether [initialize] has been called successfully.
  static bool get isInitialized {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }
}
