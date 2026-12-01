import 'dart:async';

import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Health report evaluating whether a machine's heartbeat is live or stale.
class MachineHealthState {
  final Machine machine;
  final bool isOnline;
  final bool isHeartbeatStale;
  final bool reconnected;

  const MachineHealthState({
    required this.machine,
    required this.isOnline,
    required this.isHeartbeatStale,
    this.reconnected = false,
  });
}

/// Service for machine telemetry, heartbeat staleness evaluation, and connectivity.
class MachineService {
  MachineService._();

  static String? _previousStatus;
  static Machine? _cachedMachine;
  static DateTime? _lastSyncedAt;

  static void resetTracking() {
    _previousStatus = null;
    _cachedMachine = null;
    _lastSyncedAt = null;
  }

  /// Evaluates whether [machine] is genuinely online based on its status and
  /// heartbeat freshness. If heartbeat is missing or stale, forces offline state
  /// so old machine readings are never shown as live readings.
  static MachineHealthState evaluateHealth(
    Machine machine, {
    Duration heartbeatTimeout = const Duration(minutes: 5),
  }) {
    final stale = ValidationUtils.isHeartbeatStale(
      machine.lastSeen,
      timeout: heartbeatTimeout,
    );
    final effectiveStatus =
        (stale || machine.connectionStatus == 'offline' || machine.connectionStatus == 'error')
            ? (machine.connectionStatus == 'error' ? 'error' : 'offline')
            : 'online';

    final effectiveMachine = machine.copyWith(connectionStatus: effectiveStatus);
    final reconnected = _previousStatus == 'offline' && effectiveStatus == 'online';
    _previousStatus = effectiveStatus;

    return MachineHealthState(
      machine: effectiveMachine,
      isOnline: effectiveStatus == 'online',
      isHeartbeatStale: stale,
      reconnected: reconnected,
    );
  }

  /// Safely parses a machine JSON payload, throwing [ApiErrorResponse.invalidData]
  /// if required fields are missing or malformed.
  static Machine parseMachineResponse(Map<String, dynamic> json) {
    try {
      if (!json.containsKey('id') ||
          !json.containsKey('machine_code') ||
          !json.containsKey('machine_name')) {
        throw const FormatException('Missing required machine fields');
      }
      return Machine.fromJson(json);
    } catch (_) {
      throw ApiErrorResponse.invalidData(
        message: 'Invalid machine telemetry payload received.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Fetch machine info
  // ---------------------------------------------------------------------------

  /// Fetches the primary [Machine] wrapped in [CachedDataResult].
  /// Returns `null` data when connected to Supabase and no authorized machine exists.
  static Future<CachedDataResult<Machine?>> fetchMachineWithStatus({
    bool simulateError = false,
  }) async {
    if (!simulateError && SupabaseService.isInitialized) {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) {
        return CachedDataResult(
          data: null,
          fetchedAt: DateTime.now(),
          isStale: false,
          isDemoData: false,
          error: ApiErrorResponse.unauthenticated(),
        );
      }

      try {
        final response = await RetryHelper.execute(
          () => SupabaseService.client
              .from('machines')
              .select()
              .order('created_at', ascending: true)
              .limit(1)
              .maybeSingle(),
          maxAttempts: 2,
        );
        final machine = response != null ? Machine.fromJson(response) : null;
        _cachedMachine = machine;
        _lastSyncedAt = DateTime.now();
        return CachedDataResult(
          data: machine,
          fetchedAt: _lastSyncedAt!,
          isStale: false,
          isDemoData: false,
        );
      } catch (e) {
        return CachedDataResult(
          data: _cachedMachine,
          fetchedAt: _lastSyncedAt ?? DateTime.now(),
          isStale: true,
          isDemoData: false,
          error: ApiErrorResponse.serviceUnavailable(
            message: 'Unable to reach Supabase machines table.',
          ),
        );
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (simulateError) {
      return CachedDataResult(
        data: _cachedMachine ?? MockData.machine,
        fetchedAt: _lastSyncedAt ?? DateTime.now(),
        isStale: true,
        isDemoData: true,
        error: ApiErrorResponse.serviceUnavailable(
          message: 'Offline mode: Unable to fetch machine status.',
        ),
      );
    }

    return CachedDataResult(
      data: MockData.machine,
      fetchedAt: DateTime.now(),
      isStale: false,
      isDemoData: true,
    );
  }

  /// Returns the primary [Machine] for the current user.
  static Future<Machine> fetchMachine() async {
    final result = await fetchMachineWithStatus();
    if (result.data != null) return result.data!;
    return MockData.machine;
  }

  /// Returns a [Machine] by its [machineId].
  static Future<Machine?> fetchMachineById(String machineId) async {
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) return null;
      try {
        final response = await SupabaseService.client
            .from('machines')
            .select()
            .eq('id', machineId)
            .maybeSingle();
        if (response != null) {
          return Machine.fromJson(response);
        }
        return null;
      } catch (_) {
        return null;
      }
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
      if (SupabaseService.client.auth.currentUser == null) {
        throw ApiErrorResponse.unauthenticated();
      }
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

    // Emit initial state immediately, then periodic heartbeat updates
    return () async* {
      yield MockData.machine;
      yield* Stream<Machine>.periodic(
        const Duration(seconds: 30),
        (_) => MockData.machine.copyWith(lastSeen: DateTime.now()),
      );
    }();
  }
}
