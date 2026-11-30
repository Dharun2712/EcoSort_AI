import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/waste_record.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for querying and adding waste records.
class WasteService {
  WasteService._();

  // ---------------------------------------------------------------------------
  // Fetch all records
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s for the current machine, ordered by most recent first.
  static Future<List<WasteRecord>> fetchAll() async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .select()
            .order('detected_at', ascending: false)
            .limit(50);
        final list = (response as List)
            .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    return MockData.wasteRecords;
  }

  // ---------------------------------------------------------------------------
  // Fetch by category
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s filtered to the given [category].
  static Future<List<WasteRecord>> fetchByCategory(String category) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .select()
            .eq('waste_category', category.toLowerCase())
            .order('detected_at', ascending: false)
            .limit(50);
        final list = (response as List)
            .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    return MockData.wasteRecords
        .where((r) => r.wasteCategory.toLowerCase() == category.toLowerCase())
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Fetch by date range
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s whose [detectedAt] falls between [start] and [end].
  static Future<List<WasteRecord>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
  }) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .select()
            .gte('detected_at', start.toIso8601String())
            .lte('detected_at', end.toIso8601String())
            .order('detected_at', ascending: false);
        final list = (response as List)
            .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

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
  static Future<WasteRecord> addRecord(WasteRecord record) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .insert(record.toJson())
            .select()
            .single();
        return WasteRecord.fromJson(response);
      } catch (_) {}
    }

    return record;
  }

  // ---------------------------------------------------------------------------
  // Statistics helpers
  // ---------------------------------------------------------------------------

  /// Returns category-level statistics matching the dashboard KPIs.
  static Future<Map<String, Map<String, int>>> fetchCategoryStats() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.wasteCategoryStats;
  }

  /// Returns the waste distribution percentages for the pie/donut chart.
  static Future<Map<String, double>> fetchDistribution() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return MockData.wasteDistribution;
  }

  /// Returns daily collection counts for the bar chart (7 days).
  static Future<List<Map<String, dynamic>>> fetchDailyCollection() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return MockData.dailyCollection;
  }

  /// Returns weekly trend totals for the line chart (4 weeks).
  static Future<List<int>> fetchWeeklyTrends() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return MockData.weeklyTrends;
  }
}
