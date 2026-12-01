import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/services/machine_service.dart';

void main() {
  setUp(() {
    MachineService.resetTracking();
  });

  group('MachineService Unit Tests', () {
    test('evaluates online machine with fresh heartbeat as online', () {
      final onlineMachine = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'online',
        lastSeen: DateTime.now().subtract(const Duration(seconds: 30)),
        createdAt: DateTime(2026, 1, 1),
      );

      final health = MachineService.evaluateHealth(onlineMachine);
      expect(health.isOnline, isTrue);
      expect(health.isHeartbeatStale, isFalse);
      expect(health.machine.connectionStatus, equals('online'));
    });

    test('evaluates offline machine as offline', () {
      final offlineMachine = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'offline',
        lastSeen: DateTime.now(),
        createdAt: DateTime(2026, 1, 1),
      );

      final health = MachineService.evaluateHealth(offlineMachine);
      expect(health.isOnline, isFalse);
      expect(health.machine.connectionStatus, equals('offline'));
    });

    test('missing heartbeat (lastSeen == null) forces offline status', () {
      final missingHeartbeat = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'online',
        lastSeen: null,
        createdAt: DateTime(2026, 1, 1),
      );

      final health = MachineService.evaluateHealth(missingHeartbeat);
      expect(health.isOnline, isFalse);
      expect(health.isHeartbeatStale, isTrue);
      expect(health.machine.connectionStatus, equals('offline'));
    });

    test('stale heartbeat (> timeout) forces offline status', () {
      final staleMachine = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'online',
        lastSeen: DateTime.now().subtract(const Duration(minutes: 10)),
        createdAt: DateTime(2026, 1, 1),
      );

      final health = MachineService.evaluateHealth(staleMachine);
      expect(health.isOnline, isFalse);
      expect(health.isHeartbeatStale, isTrue);
      expect(health.machine.connectionStatus, equals('offline'));
    });

    test('tracks reconnection when machine transitions from offline to online', () {
      final offline = Machine(
        id: 'eco-001',
        machineCode: 'ECO-001',
        machineName: 'Machine ECO-001',
        connectionStatus: 'offline',
        lastSeen: DateTime.now().subtract(const Duration(minutes: 10)),
        createdAt: DateTime(2026, 1, 1),
      );
      final h1 = MachineService.evaluateHealth(offline);
      expect(h1.isOnline, isFalse);
      expect(h1.reconnected, isFalse);

      final onlineAgain = offline.copyWith(
        connectionStatus: 'online',
        lastSeen: DateTime.now(),
      );
      final h2 = MachineService.evaluateHealth(onlineAgain);
      expect(h2.isOnline, isTrue);
      expect(h2.reconnected, isTrue);
    });

    test('parseMachineResponse rejects invalid machine JSON with 422', () {
      expect(
        () => MachineService.parseMachineResponse({'bad_key': 123}),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 422)),
      );
    });

    test('subscribeToChanges emits periodic machine updates', () async {
      final stream = MachineService.subscribeToChanges('eco-001');
      final firstEmit = await stream.take(1).first;
      expect(firstEmit.machineCode, equals('ECO-001'));
    });
  });
}
