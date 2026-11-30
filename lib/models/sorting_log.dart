class SortingLog {
  final String id;
  final String machineId;
  final String detectedCategory;

  /// Sorting result: 'success', 'failed', or 'retry'.
  final String sortingResult;
  final String? itemDescription;
  final DateTime recordedAt;

  const SortingLog({
    required this.id,
    required this.machineId,
    required this.detectedCategory,
    required this.sortingResult,
    this.itemDescription,
    required this.recordedAt,
  });

  factory SortingLog.fromJson(Map<String, dynamic> json) {
    return SortingLog(
      id: json['id'] as String,
      machineId: json['machine_id'] as String,
      detectedCategory: json['detected_category'] as String,
      sortingResult: json['sorting_result'] as String,
      itemDescription: json['item_description'] as String?,
      recordedAt: DateTime.parse(json['recorded_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_id': machineId,
      'detected_category': detectedCategory,
      'sorting_result': sortingResult,
      'item_description': itemDescription,
      'recorded_at': recordedAt.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'SortingLog(id: $id, category: $detectedCategory, result: $sortingResult)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SortingLog &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
