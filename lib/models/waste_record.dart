class WasteRecord {
  final String id;
  final String machineId;

  /// Waste category: 'metal', 'plastic', 'paper', or 'organic'.
  final String wasteCategory;
  final int quantity;
  final DateTime detectedAt;

  /// Classification status: 'success', 'failed', or 'pending'.
  final String? classificationStatus;
  final String? itemDescription;

  const WasteRecord({
    required this.id,
    required this.machineId,
    required this.wasteCategory,
    required this.quantity,
    required this.detectedAt,
    this.classificationStatus,
    this.itemDescription,
  });

  factory WasteRecord.fromJson(Map<String, dynamic> json) {
    return WasteRecord(
      id: json['id'] as String,
      machineId: json['machine_id'] as String,
      wasteCategory: json['waste_category'] as String,
      quantity: json['quantity'] as int? ?? 1,
      detectedAt: DateTime.parse(json['detected_at'] as String),
      classificationStatus: json['classification_status'] as String?,
      itemDescription: json['item_description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_id': machineId,
      'waste_category': wasteCategory,
      'quantity': quantity,
      'detected_at': detectedAt.toIso8601String(),
      'classification_status': classificationStatus,
      'item_description': itemDescription,
    };
  }

  @override
  String toString() =>
      'WasteRecord(id: $id, category: $wasteCategory, qty: $quantity)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WasteRecord &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
