class CollectionRecord {
  final String id;
  final String machineId;
  final String wasteCategory;
  final int quantity;
  final DateTime collectionDate;

  const CollectionRecord({
    required this.id,
    required this.machineId,
    required this.wasteCategory,
    required this.quantity,
    required this.collectionDate,
  });

  factory CollectionRecord.fromJson(Map<String, dynamic> json) {
    return CollectionRecord(
      id: json['id'] as String,
      machineId: json['machine_id'] as String,
      wasteCategory: json['waste_category'] as String,
      quantity: json['quantity'] as int? ?? 0,
      collectionDate: DateTime.parse(json['collection_date'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_id': machineId,
      'waste_category': wasteCategory,
      'quantity': quantity,
      'collection_date': collectionDate.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'CollectionRecord(id: $id, category: $wasteCategory, qty: $quantity)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollectionRecord &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
