import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/bin_status.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for bin status management with Supabase backend, cached stale
/// fallback, optimistic concurrency checks, and strict input validation.
class BinService {
  BinService._();

  static List<BinStatus>? _bins;
  static DateTime? _lastSyncedAt;

  static List<BinStatus> get _currentBins {
    _bins ??= List<BinStatus>.from(MockData.bins);
    return _bins!;
  }

  // ---------------------------------------------------------------------------
  // Fetch all bins
  // ---------------------------------------------------------------------------

  /// Returns a modifiable copy of [BinStatus] for every bin on the machine.
  static Future<List<BinStatus>> fetchAll({String? machineId}) async {
    final result = await fetchAllWithStatus(machineId: machineId);
    return result.data;
  }

  /// Returns [BinStatus] list wrapped in [CachedDataResult] indicating whether
  /// data is live, cached/stale, or demonstration preview data.
  static Future<CachedDataResult<List<BinStatus>>> fetchAllWithStatus({
    String? machineId,
    bool simulateNetworkError = false,
  }) async {
    if (!simulateNetworkError && SupabaseService.isInitialized) {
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
          var query = SupabaseService.client.from('bin_status').select();
          if (machineId != null) {
            query = query.eq('machine_id', machineId);
          }
          return query.order('waste_category');
        }, maxAttempts: 2);

        final list = (response as List)
            .map((json) => BinStatus.fromJson(json as Map<String, dynamic>))
            .toList();
        _bins = list;
        _lastSyncedAt = DateTime.now();
        return CachedDataResult(
          data: List<BinStatus>.from(list),
          fetchedAt: _lastSyncedAt!,
          isStale: false,
          isDemoData: false,
        );
      } catch (_) {
        if (_bins != null && _lastSyncedAt != null) {
          return CachedDataResult(
            data: List<BinStatus>.from(_bins!),
            fetchedAt: _lastSyncedAt!,
            isStale: true,
            isDemoData: false,
            error: ApiErrorResponse.serviceUnavailable(
              message: 'Unable to reach Supabase. Showing cached bin status.',
            ),
          );
        }
        return CachedDataResult(
          data: const [],
          fetchedAt: DateTime.now(),
          isStale: true,
          isDemoData: false,
          error: ApiErrorResponse.serviceUnavailable(
            message: 'Unable to load bin status from Supabase.',
          ),
        );
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (simulateNetworkError) {
      return CachedDataResult(
        data: List<BinStatus>.from(_currentBins),
        fetchedAt: _lastSyncedAt ?? DateTime.now(),
        isStale: true,
        isDemoData: true,
        error: ApiErrorResponse.serviceUnavailable(
          message: 'Offline mode: Showing previously cached bin levels.',
        ),
      );
    }

    return CachedDataResult(
      data: List<BinStatus>.from(_currentBins),
      fetchedAt: DateTime.now(),
      isStale: false,
      isDemoData: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Fetch single bin
  // ---------------------------------------------------------------------------

  /// Returns the [BinStatus] for the bin with the given [binId], or `null` if not found.
  static Future<BinStatus?> fetchById(String binId) async {
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) return null;
      try {
        final response = await SupabaseService.client
            .from('bin_status')
            .select()
            .eq('id', binId)
            .maybeSingle();
        if (response != null) {
          return BinStatus.fromJson(response);
        }
        return null;
      } catch (_) {
        return null;
      }
    }

    try {
      return _currentBins.firstWhere((b) => b.id == binId);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Update bin status
  // ---------------------------------------------------------------------------

  /// Updates [fillPercentage] and/or [binStatus] for [binId].
  static Future<BinStatus> updateBinStatus({
    required String binId,
    int? fillPercentage,
    String? binStatus,
    DateTime? expectedUpdatedAt,
    bool isAuthorized = true,
  }) async {
    if (!isAuthorized) {
      throw ApiErrorResponse.forbidden(
        message: 'You are not authorized to modify bin statuses.',
      );
    }

    if (fillPercentage != null &&
        !ValidationUtils.isValidBinPercentage(fillPercentage)) {
      throw ApiErrorResponse.invalidData(
        message: 'Fill percentage must be between 0 and 100.',
      );
    }

    final now = DateTime.now();

    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        throw ApiErrorResponse.unauthenticated();
      }
      final Map<String, dynamic> payload = {'updated_at': now.toIso8601String()};
      if (fillPercentage != null) payload['fill_percentage'] = fillPercentage;
      if (binStatus != null) payload['bin_status'] = binStatus;

      final response = await SupabaseService.client
          .from('bin_status')
          .update(payload)
          .eq('id', binId)
          .select()
          .single();

      final updated = BinStatus.fromJson(response);
      if (_bins != null) {
        final index = _bins!.indexWhere((b) => b.id == binId);
        if (index != -1) _bins![index] = updated;
      }
      return updated;
    }

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) {
      throw ApiErrorResponse.notFound(message: 'Bin $binId not found.');
    }

    final existing = _currentBins[index];
    if (expectedUpdatedAt != null &&
        !existing.updatedAt.isAtSameMomentAs(expectedUpdatedAt)) {
      throw ApiErrorResponse.conflict(
        message: 'Bin $binId was updated by another operator. Please refresh.',
      );
    }

    final computedStatus = binStatus ??
        (fillPercentage != null
            ? (fillPercentage >= 90
                ? 'full'
                : (fillPercentage >= 75 ? 'almost_full' : 'normal'))
            : existing.binStatus);

    final updated = existing.copyWith(
      fillPercentage: fillPercentage,
      binStatus: computedStatus,
      updatedAt: now,
    );
    _currentBins[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Mark bin as emptied
  // ---------------------------------------------------------------------------

  /// Marks [binId] as emptied (resets fill to 0% and status to `'normal'`).
  static Future<BinStatus> markAsEmptied(
    String binId, {
    bool isAuthorized = true,
    bool simulateFailure = false,
  }) async {
    if (!isAuthorized) {
      throw ApiErrorResponse.forbidden(
        message: 'Unauthorized: Operator lacks permission to empty bins.',
      );
    }

    if (simulateFailure) {
      throw ApiErrorResponse.serviceUnavailable(
        message: 'Failed to reset bin status: Cloud database unreachable.',
      );
    }

    final now = DateTime.now();

    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) {
        throw ApiErrorResponse.unauthenticated();
      }
      final response = await SupabaseService.client
          .from('bin_status')
          .update({
            'fill_percentage': 0,
            'bin_status': 'normal',
            'last_emptied_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          })
          .eq('id', binId)
          .select()
          .single();

      final updated = BinStatus.fromJson(response);
      if (_bins != null) {
        final index = _bins!.indexWhere((b) => b.id == binId);
        if (index != -1) _bins![index] = updated;
      }
      return updated;
    }

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) {
      throw ApiErrorResponse.notFound(message: 'Bin $binId not found.');
    }

    final updated = _currentBins[index].copyWith(
      fillPercentage: 0,
      binStatus: 'normal',
      lastEmptiedAt: now,
      updatedAt: now,
    );
    _currentBins[index] = updated;
    return updated;
  }

  /// Resets the in-memory bin data back to the original mock values.
  static void reset() {
    _bins = null;
    _lastSyncedAt = null;
  }
}
