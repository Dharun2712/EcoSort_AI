import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/services/bin_service.dart';
import 'package:ecosort_ai/services/machine_service.dart';
import 'package:ecosort_ai/services/waste_service.dart';

void main() {
  setUp(() {
    MachineService.resetTracking();
    BinService.reset();
    WasteService.reset();
  });

  group('Offline Recovery Integration Flow', () {
    test('recovers safely across Supabase outage, ESP32 heartbeat loss, and offline queue flush', () async {
      // 1. Supabase outage returns cached/stale bins and waste records
      final staleBins = await BinService.fetchAllWithStatus(simulateNetworkError: true);
      expect(staleBins.isStale, isTrue);
      expect(staleBins.data.length, equals(4));

      final staleWaste = await WasteService.fetchWithFallback(simulateFailure: true);
      expect(staleWaste.isStale, isTrue);
      expect(staleWaste.data, isNotEmpty);

      // 2. ESP32 heartbeat loss marks machine offline while preserving timestamp
      final disconnected = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'online',
        lastSeen: DateTime.now().subtract(const Duration(minutes: 15)),
        createdAt: DateTime(2026, 1, 1),
      );
      final offlineHealth = MachineService.evaluateHealth(disconnected);
      expect(offlineHealth.isOnline, isFalse);
      expect(offlineHealth.isHeartbeatStale, isTrue);

      // 3. Safe idempotent writes queue offline; hardware commands rejected
      final queue = OfflineWriteQueue();
      expect(
        () => queue.enqueue(
          QueuedWriteOperation(
            idempotencyKey: 'ctrl-1',
            operationType: 'servo_actuate',
            payload: {'channel': 2},
          ),
        ),
        throwsArgumentError,
      );

      queue.enqueue(
        QueuedWriteOperation(
          idempotencyKey: 'rec-sync-1',
          operationType: 'waste_record_insert',
          payload: {'waste_category': 'paper', 'quantity': 1},
        ),
      );

      // 4. Connectivity returns: machine reconnects & queue flushes safely
      final reconnectedHealth = MachineService.evaluateHealth(
        disconnected.copyWith(connectionStatus: 'online', lastSeen: DateTime.now()),
      );
      expect(reconnectedHealth.isOnline, isTrue);
      expect(reconnectedHealth.reconnected, isTrue);

      final flushedCount = await queue.flush((op) async {
        expect(op.operationType, equals('waste_record_insert'));
      });
      expect(flushedCount, equals(1));
      expect(queue.pendingOperations, isEmpty);
    });
  });
}
