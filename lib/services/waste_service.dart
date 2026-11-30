import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/waste_record.dart';

/// Service for waste records.
///
/// Currently returns mock data but is structured so that every method can be
/// swapped to a real Supabase query without changing the call-sites.
class WasteService {
  WasteService._();

  // ---------------------------------------------------------------------------
  // Fetch all records
  // ---------------------------------------------------------------------------

  /// Returns every [WasteRecord] for the current machine, ordered by most
  /// recent first.
  static Future<List<WasteRecord>> fetchAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return MockData.wasteRecords;
  }

  // ---------------------------------------------------------------------------
  // Fetch by category
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s filtered to the given [category].
  ///
  /// Valid categories: `'metal'`, `'plastic'`, `'paper'`, `'organic'`.
  static Future<List<WasteRecord>> fetchByCategory(String category) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return MockData.wasteRecords
        .where((r) => r.wasteCategory == category)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Fetch by date range
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s whose [detectedAt] falls between [start] and
  /// [end] (inclusive).
  static Future<List<WasteRecord>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return MockData.wasteRecords
        .where((r) =>
            (r.detectedAt.isAfter(start) ||
                r.detectedAt.isAtSameMomentAs(start)) &&
            (r.detectedAt.isBefore(end) || r.detectedAt.isAtSameMomentAs(end)))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Add record
  // ---------------------------------------------------------------------------

  /// Persists a new [WasteRecord].
  ///
  /// In production this will insert into the `waste_records` table and return
  /// the server-generated record. For now it returns the provided record
  /// unchanged.
  static Future<WasteRecord> addRecord(WasteRecord record) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // In production: insert into Supabase and return the response.
    return record;
  }

  // ---------------------------------------------------------------------------
  // Statistics helpers
  // ---------------------------------------------------------------------------

  /// Returns category-level statistics matching the dashboard KPIs.
  static Future<Map<String, Map<String, int>>> fetchCategoryStats() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return MockData.wasteCategoryStats;
  }

  /// Returns the waste distribution percentages for the pie/donut chart.
  static Future<Map<String, double>> fetchDistribution() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.wasteDistribution;
  }

  /// Returns daily collection counts for the bar chart (7 days).
  static Future<List<Map<String, dynamic>>> fetchDailyCollection() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.dailyCollection;
  }

  /// Returns weekly trend totals for the line chart (4 weeks).
  static Future<List<int>> fetchWeeklyTrends() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.weeklyTrends;
  }
}
