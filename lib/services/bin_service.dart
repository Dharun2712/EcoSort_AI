import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/bin_status.dart';

/// Service for bin status management.
///
/// Currently returns mock data but is structured so that every method can be
/// swapped to a real Supabase query without changing the call-sites.
class BinService {
  BinService._();

  // Internal mutable copy of the demo bins so that updates and "empty"
  // operations are reflected within the same session.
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
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return List<BinStatus>.unmodifiable(_currentBins);
  }

  // ---------------------------------------------------------------------------
  // Fetch single bin
  // ---------------------------------------------------------------------------

  /// Returns the [BinStatus] for the bin with the given [binId], or `null` if
  /// not found.
  static Future<BinStatus?> fetchById(String binId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    try {
      return _currentBins.firstWhere((b) => b.id == binId);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Update bin status
  // ---------------------------------------------------------------------------

  /// Updates the [fillPercentage] and/or [binStatus] for the bin identified
  /// by [binId].
  ///
  /// Returns the updated [BinStatus].
  static Future<BinStatus> updateBinStatus({
    required String binId,
    int? fillPercentage,
    String? binStatus,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) {
      throw Exception('Bin $binId not found');
    }

    final updated = _currentBins[index].copyWith(
      fillPercentage: fillPercentage,
      binStatus: binStatus,
      updatedAt: DateTime.now(),
    );
    _currentBins[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Mark bin as emptied
  // ---------------------------------------------------------------------------

  /// Marks the bin identified by [binId] as emptied — resets the fill
  /// percentage to 0 and the status to `'normal'`.
  ///
  /// Returns the updated [BinStatus].
  static Future<BinStatus> markAsEmptied(String binId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final index = _currentBins.indexWhere((b) => b.id == binId);
    if (index == -1) {
      throw Exception('Bin $binId not found');
    }

    final updated = _currentBins[index].copyWith(
      fillPercentage: 0,
      binStatus: 'normal',
      lastEmptiedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _currentBins[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Reset (useful for testing / demo resets)
  // ---------------------------------------------------------------------------

  /// Resets the in-memory bin data back to the original mock values.
  static void reset() {
    _bins = null;
  }
}
