import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/waste_record.dart';
import 'package:ecosort_ai/services/auth_service.dart';
import 'package:ecosort_ai/services/bin_service.dart';
import 'package:ecosort_ai/services/machine_service.dart';
import 'package:ecosort_ai/services/notification_service.dart';
import 'package:ecosort_ai/services/waste_service.dart';

/// Supabase Integration Contract & Non-Destructive Flow Verification.
///
/// Note: Automated tests do not hit production Supabase tables destructively.
/// Set `--dart-define=RUN_LIVE_SUPABASE_TESTS=true` against a dedicated
/// development/test Supabase instance when running live DB checks.
void main() {
  const bool runLiveSupabase = bool.fromEnvironment('RUN_LIVE_SUPABASE_TESTS', defaultValue: false);

  setUp(() {
    AuthService.resetTestState(authenticated: true);
    BinService.reset();
    WasteService.reset();
    NotificationService.reset();
  });

  group('Supabase Integration Contract Tests', () {
    test('end-to-end data retrieval contract across machines, bins, waste, and notifications', () async {
      final machine = await MachineService.fetchMachine();
      expect(machine.machineCode, equals('ECO-001'));

      final bins = await BinService.fetchAll();
      expect(bins.length, equals(4));

      final waste = await WasteService.fetchAll();
      expect(waste, isNotEmpty);

      final notifications = await NotificationService.fetchAll();
      expect(notifications, isNotEmpty);
    });

    test('rejects unauthorized database modifications (RLS enforcement contract)', () async {
      expect(
        () => BinService.markAsEmptied('bin-1', isAuthorized: false),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 403)),
      );
    });

    test('prevents duplicate record insertion and validates category constraints', () async {
      final record = WasteRecord(
        id: 'wr-integration-001',
        machineId: 'eco-001',
        wasteCategory: 'plastic',
        quantity: 2,
        detectedAt: DateTime.now(),
        classificationStatus: 'success',
        itemDescription: 'HDPE Jug',
      );

      final inserted = await WasteService.addRecord(record);
      expect(inserted.id, equals('wr-integration-001'));

      expect(
        () => WasteService.addRecord(record),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 409)),
      );
    });

    test('handles database timeout gracefully', () async {
      expect(
        () => WasteService.fetchAll(simulateTimeout: true),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 504)),
      );
    });

    test(
      'live Supabase project smoke check (dedicated dev/test project only)',
      () async {
        // Executed only when RUN_LIVE_SUPABASE_TESTS=true
        final machine = await MachineService.fetchMachine();
        expect(machine.machineCode, isNotEmpty);
      },
      skip: runLiveSupabase
          ? false
          : 'Skipped live production DB write/read to protect production data (pass --dart-define=RUN_LIVE_SUPABASE_TESTS=true on dev/test project).',
    );
  });
}
