import 'dart:async';

import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for machine telemetry and connectivity.
class MachineService {
  MachineService._();

  // ---------------------------------------------------------------------------
  // Fetch machine info
  // ---------------------------------------------------------------------------

  /// Returns the primary [Machine] for the current user.
  static Future<Machine> fetchMachine() async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('machines')
            .select()
            .limit(1)
            .maybeSingle();
        if (response != null) {
          return Machine.fromJson(response);
        }
      } catch (_) {}
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    return MockData.machine;
  }

  /// Returns a [Machine] by its [machineId].
  static Future<Machine?> fetchMachineById(String machineId) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('machines')
            .select()
            .eq('id', machineId)
            .maybeSingle();
        if (response != null) {
          return Machine.fromJson(response);
        }
      } catch (_) {}
    }

    final machine = MockData.machine;
    if (machine.id == machineId) return machine;
    return null;
  }

  // ---------------------------------------------------------------------------
  // Update connection status
  // ---------------------------------------------------------------------------

  /// Updates the [connectionStatus] of the machine identified by [machineId].
  static Future<Machine> updateConnectionStatus({
    required String machineId,
    required String connectionStatus,
  }) async {
    final now = DateTime.now();

    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('machines')
            .update({
              'connection_status': connectionStatus,
              'last_seen': now.toIso8601String(),
            })
            .eq('id', machineId)
            .select()
            .single();
        return Machine.fromJson(response);
      } catch (_) {}
    }

    return MockData.machine.copyWith(
      connectionStatus: connectionStatus,
      lastSeen: now,
    );
  }

  // ---------------------------------------------------------------------------
  // Realtime subscription
  // ---------------------------------------------------------------------------

  /// Returns a stream that emits the latest [Machine] state whenever it changes.
  static Stream<Machine> subscribeToChanges(String machineId) {
    if (SupabaseService.isInitialized) {
      try {
        return SupabaseService.client
            .from('machines')
            .stream(primaryKey: ['id'])
            .eq('id', machineId)
            .map((list) =>
                list.isNotEmpty ? Machine.fromJson(list.first) : MockData.machine);
      } catch (_) {}
    }

    return Stream<Machine>.periodic(
      const Duration(seconds: 30),
      (_) => MockData.machine.copyWith(lastSeen: DateTime.now()),
    );
  }
}
