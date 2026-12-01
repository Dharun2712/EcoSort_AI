import 'dart:async';

import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/sorting_log.dart';
import 'package:ecosort_ai/models/waste_record.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Aggregated waste collection counts computed strictly from actual records.
class WasteDashboardStats {
  final int totalCount;
  final int todayCount;
  final Map<String, int> categoryCounts;

  const WasteDashboardStats({
    required this.totalCount,
    required this.todayCount,
    required this.categoryCounts,
  });

  factory WasteDashboardStats.empty() => const WasteDashboardStats(
        totalCount: 0,
        todayCount: 0,
        categoryCounts: {
          'plastic': 0,
          'metal': 0,
          'paper': 0,
          'organic': 0,
        },
      );

  factory WasteDashboardStats.fromRecords(List<WasteRecord> records) {
    final now = DateTime.now();
    var total = 0;
    var today = 0;
    final counts = <String, int>{
      'plastic': 0,
      'metal': 0,
      'paper': 0,
      'organic': 0,
    };

    for (final r in records) {
      final qty = r.quantity;
      total += qty;

      final localDetected = r.detectedAt.toLocal();
      if (localDetected.year == now.year &&
          localDetected.month == now.month &&
          localDetected.day == now.day) {
        today += qty;
      }

      final cat = r.wasteCategory.toLowerCase();
      if (counts.containsKey(cat)) {
        counts[cat] = (counts[cat] ?? 0) + qty;
      }
    }

    return WasteDashboardStats(
      totalCount: total,
      todayCount: today,
      categoryCounts: counts,
    );
  }
}

/// Service for querying and adding waste records and sorting logs with pagination,
/// duplicate prevention, category validation, timeout handling, and cached fallback.
class WasteService {
  WasteService._();

  static List<WasteRecord>? _recordsCache;
  static List<SortingLog>? _sortingLogsCache;
  static DateTime? _lastSyncedAt;
  static final Set<String> _submittedRecordIds = {};

  static List<WasteRecord> get _currentRecords {
    _recordsCache ??= List<WasteRecord>.from(MockData.wasteRecords);
    return _recordsCache!;
  }

  /// Resets in-memory state for isolated testing.
  static void reset() {
    _recordsCache = null;
    _sortingLogsCache = null;
    _lastSyncedAt = null;
    _submittedRecordIds.clear();
  }

  // ---------------------------------------------------------------------------
  // Fetch all records (with optional pagination and machine filter)
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s for [machineId] (or all authorized records),
  /// ordered by most recent first.
  static Future<List<WasteRecord>> fetchAll({
    String? machineId,
    int page = 0,
    int pageSize = 100,
    bool simulateEmpty = false,
    bool simulateTimeout = false,
  }) async {
    if (simulateTimeout) {
      throw ApiErrorResponse.gatewayTimeout(
        message: 'Database request timed out while fetching waste records.',
      );
    }

    if (simulateEmpty) {
      return const [];
    }

    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        throw ApiErrorResponse.unauthenticated();
      }

      final start = page * pageSize;
      final end = start + pageSize - 1;
      final response = await RetryHelper.execute(() {
        var query = SupabaseService.client.from('waste_records').select();
        if (machineId != null) {
          query = query.eq('machine_id', machineId);
        }
        return query.order('detected_at', ascending: false).range(start, end);
      }, maxAttempts: 2);

      final list = (response as List)
          .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
          .toList();
      _recordsCache = list;
      _lastSyncedAt = DateTime.now();
      return list;
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    final start = page * pageSize;
    if (start >= _currentRecords.length) {
      return const [];
    }
    final end = (start + pageSize).clamp(0, _currentRecords.length);
    return List<WasteRecord>.from(_currentRecords.sublist(start, end));
  }

  /// Fetches waste records along with cache/staleness status.
  static Future<CachedDataResult<List<WasteRecord>>> fetchWithFallback({
    String? machineId,
    bool simulateFailure = false,
  }) async {
    try {
      if (simulateFailure) {
        throw TimeoutException('Simulated Supabase failure');
      }
      final records = await fetchAll(machineId: machineId);
      return CachedDataResult(
        data: records,
        fetchedAt: _lastSyncedAt ?? DateTime.now(),
        isStale: false,
        isDemoData: !SupabaseService.isInitialized,
      );
    } catch (_) {
      final cached = _recordsCache ??
          (!SupabaseService.isInitialized ? _currentRecords : <WasteRecord>[]);
      return CachedDataResult(
        data: List<WasteRecord>.from(cached),
        fetchedAt: _lastSyncedAt ?? DateTime.now(),
        isStale: true,
        isDemoData: !SupabaseService.isInitialized,
        error: ApiErrorResponse.serviceUnavailable(
          message: 'Cloud database unreachable. Displaying cached waste records.',
        ),
      );
    }
  }

  /// Fetches real waste statistics computed from `waste_records`.
  /// In demo mode (uninitialized Supabase), returns [MockData] preview counts.
  static Future<CachedDataResult<WasteDashboardStats>> fetchDashboardStats({
    String? machineId,
  }) async {
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        return CachedDataResult(
          data: WasteDashboardStats.empty(),
          fetchedAt: DateTime.now(),
          isStale: false,
          isDemoData: false,
          error: ApiErrorResponse.unauthenticated(),
        );
      }

      try {
        final records = await fetchAll(machineId: machineId, pageSize: 500);
        return CachedDataResult(
          data: WasteDashboardStats.fromRecords(records),
          fetchedAt: DateTime.now(),
          isStale: false,
          isDemoData: false,
        );
      } catch (_) {
        final fallback = _recordsCache != null
            ? WasteDashboardStats.fromRecords(_recordsCache!)
            : WasteDashboardStats.empty();
        return CachedDataResult(
          data: fallback,
          fetchedAt: _lastSyncedAt ?? DateTime.now(),
          isStale: true,
          isDemoData: false,
          error: ApiErrorResponse.serviceUnavailable(
            message: 'Unable to load live waste statistics from Supabase.',
          ),
        );
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    return CachedDataResult(
      data: const WasteDashboardStats(
        totalCount: MockData.totalWasteCollected,
        todayCount: MockData.todayItems,
        categoryCounts: {
          'plastic': MockData.plasticCount,
          'metal': MockData.metalCount,
          'paper': MockData.paperCount,
          'organic': MockData.organicCount,
        },
      ),
      fetchedAt: DateTime.now(),
      isStale: false,
      isDemoData: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Recent Sorting Logs (sorting_logs table)
  // ---------------------------------------------------------------------------

  /// Fetches recent sorting activity from `sorting_logs`.
  static Future<CachedDataResult<List<SortingLog>>> fetchRecentSortingLogs({
    String? machineId,
    int limit = 5,
  }) async {
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        return CachedDataResult(
          data: const [],
          fetchedAt: DateTime.now(),
          isStale: false,
          isDemoData: false,
          error: ApiErrorResponse.unauthenticated(),
        );
      }

      try {
        final response = await RetryHelper.execute(() {
          var query = SupabaseService.client.from('sorting_logs').select();
          if (machineId != null) {
            query = query.eq('machine_id', machineId);
          }
          return query.order('recorded_at', ascending: false).limit(limit);
        }, maxAttempts: 2);

        final list = (response as List)
            .map((json) => SortingLog.fromJson(json as Map<String, dynamic>))
            .toList();
        _sortingLogsCache = list;
        _lastSyncedAt = DateTime.now();
        return CachedDataResult(
          data: list,
          fetchedAt: _lastSyncedAt!,
          isStale: false,
          isDemoData: false,
        );
      } catch (_) {
        return CachedDataResult(
          data: _sortingLogsCache ?? const [],
          fetchedAt: _lastSyncedAt ?? DateTime.now(),
          isStale: true,
          isDemoData: false,
          error: ApiErrorResponse.serviceUnavailable(
            message: 'Unable to load sorting activity from Supabase.',
          ),
        );
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    return CachedDataResult(
      data: List<SortingLog>.from(MockData.recentActivity.take(limit)),
      fetchedAt: DateTime.now(),
      isStale: false,
      isDemoData: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Fetch by category
  // ---------------------------------------------------------------------------

  /// Returns [WasteRecord]s filtered to the given [category].
  /// Returns an empty list for unsupported categories without throwing.
  static Future<List<WasteRecord>> fetchByCategory(String category) async {
    if (!ValidationUtils.isValidWasteCategory(category)) {
      return const [];
    }

    final normalized = category.toLowerCase().trim();
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) return const [];
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .select()
            .eq('waste_category', normalized)
            .order('detected_at', ascending: false)
            .limit(50);
        return (response as List)
            .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
            .toList();
      } catch (_) {
        return const [];
      }
    }

    return _currentRecords
        .where((r) => r.wasteCategory.toLowerCase() == normalized)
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
    if (end.isBefore(start)) {
      throw ApiErrorResponse.validationError(
        message: 'End date cannot precede start date.',
      );
    }

    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) return const [];
      try {
        final response = await SupabaseService.client
            .from('waste_records')
            .select()
            .gte('detected_at', start.toIso8601String())
            .lte('detected_at', end.toIso8601String())
            .order('detected_at', ascending: false);
        return (response as List)
            .map((json) => WasteRecord.fromJson(json as Map<String, dynamic>))
            .toList();
      } catch (_) {
        return const [];
      }
    }

    return _currentRecords
        .where((r) =>
            (r.detectedAt.isAfter(start) ||
                r.detectedAt.isAtSameMomentAs(start)) &&
            (r.detectedAt.isBefore(end) || r.detectedAt.isAtSameMomentAs(end)))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Add record (with category validation and duplicate prevention)
  // ---------------------------------------------------------------------------

  /// Persists a new [WasteRecord], rejecting invalid categories or duplicates.
  static Future<WasteRecord> addRecord(WasteRecord record) async {
    if (!ValidationUtils.isValidWasteCategory(record.wasteCategory)) {
      throw ApiErrorResponse.invalidData(
        message:
            'Unsupported waste category "${record.wasteCategory}". Allowed: metal, plastic, paper, organic.',
      );
    }

    if (record.quantity <= 0) {
      throw ApiErrorResponse.validationError(
        message: 'Quantity must be greater than zero.',
      );
    }

    if (_submittedRecordIds.contains(record.id) ||
        (!SupabaseService.isInitialized &&
            _currentRecords.any((r) => r.id == record.id))) {
      throw ApiErrorResponse.conflict(
        message: 'Duplicate waste record "${record.id}" rejected.',
      );
    }

    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        throw ApiErrorResponse.unauthenticated();
      }
      final response = await SupabaseService.client
          .from('waste_records')
          .insert(record.toJson())
          .select()
          .single();
      final saved = WasteRecord.fromJson(response);
      _submittedRecordIds.add(saved.id);
      _recordsCache?.insert(0, saved);
      return saved;
    }

    _submittedRecordIds.add(record.id);
    _currentRecords.insert(0, record);
    return record;
  }

  // ---------------------------------------------------------------------------
  // Statistics helpers
  // ---------------------------------------------------------------------------

  static Future<Map<String, Map<String, int>>> fetchCategoryStats() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return MockData.wasteCategoryStats;
  }

  static Future<Map<String, double>> fetchDistribution() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return MockData.wasteDistribution;
  }

  static Future<List<Map<String, dynamic>>> fetchDailyCollection() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return MockData.dailyCollection;
  }

  static Future<List<int>> fetchWeeklyTrends() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return MockData.weeklyTrends;
  }
}
