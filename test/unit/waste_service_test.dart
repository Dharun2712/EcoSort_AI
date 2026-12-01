import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/waste_record.dart';
import 'package:ecosort_ai/services/waste_service.dart';

void main() {
  setUp(() {
    WasteService.reset();
  });

  group('WasteService Unit Tests', () {
    test('fetchAll returns populated waste records and supports pagination', () async {
      final all = await WasteService.fetchAll();
      expect(all.length, greaterThanOrEqualTo(6));

      final page0 = await WasteService.fetchAll(page: 0, pageSize: 3);
      final page1 = await WasteService.fetchAll(page: 1, pageSize: 3);
      expect(page0.length, equals(3));
      expect(page1.length, equals(3));
      expect(page0.first.id, isNot(equals(page1.first.id)));

      final outOfBoundsPage = await WasteService.fetchAll(page: 50, pageSize: 10);
      expect(outOfBoundsPage, isEmpty);
    });

    test('handles empty waste records gracefully', () async {
      final empty = await WasteService.fetchAll(simulateEmpty: true);
      expect(empty, isEmpty);
    });

    test('handles database timeout with ApiErrorResponse 504', () async {
      expect(
        () => WasteService.fetchAll(simulateTimeout: true),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 504)),
      );
    });

    test('fetchWithFallback returns cached stale data when cloud fails', () async {
      final result = await WasteService.fetchWithFallback(simulateFailure: true);
      expect(result.isStale, isTrue);
      expect(result.isLive, isFalse);
      expect(result.data, isNotEmpty);
      expect(result.error?.code, equals(503));
    });

    test('category filtering works and rejects invalid category', () async {
      final plastic = await WasteService.fetchByCategory('plastic');
      expect(plastic, isNotEmpty);
      expect(plastic.every((r) => r.wasteCategory == 'plastic'), isTrue);

      final invalid = await WasteService.fetchByCategory('glass');
      expect(invalid, isEmpty);
    });

    test('date filtering returns records in range and rejects inverted range', () async {
      final now = DateTime.now();
      final start = now.subtract(const Duration(hours: 3));
      final end = now.add(const Duration(hours: 1));
      final records = await WasteService.fetchByDateRange(start: start, end: end);
      expect(records, isNotEmpty);

      expect(
        () => WasteService.fetchByDateRange(start: end, end: start),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 400)),
      );
    });

    test('addRecord rejects invalid waste category and duplicate IDs', () async {
      final invalidCatRecord = WasteRecord(
        id: 'wr-invalid-cat',
        machineId: 'eco-001',
        wasteCategory: 'glass',
        quantity: 1,
        detectedAt: DateTime.now(),
      );
      expect(
        () => WasteService.addRecord(invalidCatRecord),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 422)),
      );

      final validRecord = WasteRecord(
        id: 'wr-unique-100',
        machineId: 'eco-001',
        wasteCategory: 'metal',
        quantity: 1,
        detectedAt: DateTime.now(),
        classificationStatus: 'success',
        itemDescription: 'Copper Coil',
      );
      final added = await WasteService.addRecord(validRecord);
      expect(added.id, equals('wr-unique-100'));

      // Duplicate submission rejected with 409 Conflict
      expect(
        () => WasteService.addRecord(validRecord),
        throwsA(isA<ApiErrorResponse>().having((e) => e.code, 'code', 409)),
      );
    });

    test('WasteDashboardStats aggregates real records and fetchRecentSortingLogs returns logs', () async {
      final now = DateTime.now();
      final records = [
        WasteRecord(
          id: 'r1',
          machineId: 'm1',
          wasteCategory: 'plastic',
          quantity: 3,
          detectedAt: now,
        ),
        WasteRecord(
          id: 'r2',
          machineId: 'm1',
          wasteCategory: 'metal',
          quantity: 2,
          detectedAt: now.subtract(const Duration(days: 2)),
        ),
      ];

      final stats = WasteDashboardStats.fromRecords(records);
      expect(stats.totalCount, equals(5));
      expect(stats.todayCount, equals(3));
      expect(stats.categoryCounts['plastic'], equals(3));
      expect(stats.categoryCounts['metal'], equals(2));
      expect(stats.categoryCounts['paper'], equals(0));

      final logsRes = await WasteService.fetchRecentSortingLogs(limit: 3);
      expect(logsRes.data.length, equals(3));
      expect(logsRes.isDemoData, isTrue);
    });
  });
}
