import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/services/bin_service.dart';

void main() {
  group('BinService Unit Tests', () {
    setUp(() {
      BinService.reset();
    });

    test('recognizes normal, almost_full, and full bin states', () async {
      final bins = await BinService.fetchAll();
      expect(bins.length, equals(4));
      expect(bins.any((b) => b.binStatus == 'normal'), isTrue);
      expect(bins.any((b) => b.binStatus == 'almost_full'), isTrue);
      expect(bins.any((b) => b.binStatus == 'full'), isTrue);
    });

    test('rejects invalid percentage (< 0 or > 100) with 422', () async {
      expect(
        () => BinService.updateBinStatus(binId: 'bin-1', fillPercentage: -5),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 422)),
      );
      expect(
        () => BinService.updateBinStatus(binId: 'bin-1', fillPercentage: 105),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 422)),
      );
    });

    test('handles missing bin with 404 Not Found', () async {
      expect(await BinService.fetchById('bin-missing'), isNull);
      expect(
        () => BinService.updateBinStatus(binId: 'bin-missing', fillPercentage: 50),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 404)),
      );
      expect(
        () => BinService.markAsEmptied('bin-missing'),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 404)),
      );
    });

    test('successful reset sets fill to 0% and status to normal', () async {
      final emptied = await BinService.markAsEmptied('bin-4');
      expect(emptied.fillPercentage, equals(0));
      expect(emptied.binStatus, equals('normal'));
      expect(emptied.lastEmptiedAt, isNotNull);
    });

    test('failed reset throws retryable 503 error', () async {
      expect(
        () => BinService.markAsEmptied('bin-4', simulateFailure: true),
        throwsA(
          isA<ApiErrorResponse>()
              .having((e) => e.code, 'code', 503)
              .having((e) => e.retryable, 'retryable', true),
        ),
      );
    });

    test('concurrent update with stale timestamp throws 409 Conflict', () async {
      final bin = await BinService.fetchById('bin-1');
      final staleTimestamp = bin!.updatedAt.subtract(const Duration(minutes: 2));

      expect(
        () => BinService.updateBinStatus(
          binId: 'bin-1',
          fillPercentage: 60,
          expectedUpdatedAt: staleTimestamp,
        ),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 409)),
      );
    });

    test('unauthorized update or reset throws 403 Forbidden', () async {
      expect(
        () => BinService.updateBinStatus(
          binId: 'bin-1',
          fillPercentage: 50,
          isAuthorized: false,
        ),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 403)),
      );
      expect(
        () => BinService.markAsEmptied('bin-1', isAuthorized: false),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 403)),
      );
    });
  });
}
