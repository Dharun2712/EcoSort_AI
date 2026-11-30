import 'dart:async';

import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/machine.dart';

/// Service for machine data.
///
/// Currently returns mock data but is structured so that every method can be
/// swapped to a real Supabase query without changing the call-sites.
class MachineService {
  MachineService._();

  // ---------------------------------------------------------------------------
  // Fetch machine info
  // ---------------------------------------------------------------------------

  /// Returns the primary [Machine] for the current user.
  ///
  /// In production this will query the `machines` table; for now it returns
  /// demo data.
  static Future<Machine> fetchMachine() async {
    // Simulate network latency.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return MockData.machine;
  }

  /// Returns a [Machine] by its [machineId].
  static Future<Machine?> fetchMachineById(String machineId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final machine = MockData.machine;
    if (machine.id == machineId) return machine;
    return null;
  }

  // ---------------------------------------------------------------------------
  // Update connection status
  // ---------------------------------------------------------------------------

  /// Updates the [connectionStatus] of the machine identified by [machineId].
  ///
  /// Valid values: `'online'`, `'offline'`, `'error'`.
  static Future<Machine> updateConnectionStatus({
    required String machineId,
    required String connectionStatus,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // In production: update Supabase row and return the updated record.
    return MockData.machine.copyWith(
      connectionStatus: connectionStatus,
      lastSeen: DateTime.now(),
    );
  }

  // ---------------------------------------------------------------------------
  // Realtime subscription
  // ---------------------------------------------------------------------------

  /// Returns a stream that emits the latest [Machine] state whenever it
  /// changes.
  ///
  /// In production this will use Supabase Realtime; here we simulate periodic
  /// heartbeats.
  static Stream<Machine> subscribeToChanges(String machineId) {
    return Stream<Machine>.periodic(
      const Duration(seconds: 30),
      (_) => MockData.machine.copyWith(lastSeen: DateTime.now()),
    );
  }
}
