import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/bin_status.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for bin status management with Supabase backend and in-memory fallback.
class BinService {
  BinService._();

  static List<BinStatus>? _bins;

  static List<BinStatus> get _currentBins {
    _bins ??= List<BinStatus>.from(MockData.bins);
    return _bins!;
  }

  // ---------------------------------------------------------------------------
  // Fetch all bins
  // ---------------------------------------------------------------------------

  /// Returns the [BinStatus] for every bin on the current machine.
  static Future<List<BinStatus>> fetchAll() async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('bin_status')
            .select()
            .order('waste_category');
        final list = (response as List)
            .map((json) => BinStatus.fromJson(json as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) {
          _bins = list;
          return list;
        }
      } catch (_) {
        // Fall back to local demonstration dataset
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List<BinStatus>.unmodifiable(_currentBins);
  }

  // ---------------------------------------------------------------------------
  // Fetch single bin
  // ---------------------------------------------------------------------------

  /// Returns the [BinStatus] for the bin with the given [binId], or `null` if not found.
  static Future<BinStatus?> fetchById(String binId) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('bin_status')
            .select()
            .eq('id', binId)
            .maybeSingle();
        if (response != null) {
          return BinStatus.fromJson(response);
        }
      } catch (_) {}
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

  /// Updates the [fillPercentage] and/or [binStatus] for the bin identified by [binId].
  static Future<BinStatus> updateBinStatus({
    required String binId,
    int? fillPercentage,
    String? binStatus,
  }) async {
    final now = DateTime.now();

    if (SupabaseService.isInitialized) {
      try {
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
        final index = _currentBins.indexWhere((b) => b.id == binId);
        if (index != -1) _currentBins[index] = updated;
        return updated;
      } catch (_) {}
    }

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) throw Exception('Bin $binId not found');

    final updated = _currentBins[index].copyWith(
      fillPercentage: fillPercentage,
      binStatus: binStatus,
      updatedAt: now,
    );
    _currentBins[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Mark bin as emptied
  // ---------------------------------------------------------------------------

  /// Marks the bin identified by [binId] as emptied (resets fill to 0% and status to normal).
  static Future<BinStatus> markAsEmptied(String binId) async {
    final now = DateTime.now();

    if (SupabaseService.isInitialized) {
      try {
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
        final index = _currentBins.indexWhere((b) => b.id == binId);
        if (index != -1) _currentBins[index] = updated;
        return updated;
      } catch (_) {}
    }

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) throw Exception('Bin $binId not found');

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
  }
}
