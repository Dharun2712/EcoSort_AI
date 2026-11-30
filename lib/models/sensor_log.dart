class SensorLog {
  final String id;
  final String machineId;

  /// Sensor type: 'inductive', 'moisture', 'color', or 'conveyor'.
  final String sensorType;
  final String? sensorValue;

  /// Sensor status: 'active', 'inactive', or 'error'.
  final String sensorStatus;
  final DateTime recordedAt;

  const SensorLog({
    required this.id,
    required this.machineId,
    required this.sensorType,
    this.sensorValue,
    required this.sensorStatus,
    required this.recordedAt,
  });

  factory SensorLog.fromJson(Map<String, dynamic> json) {
    return SensorLog(
      id: json['id'] as String,
      machineId: json['machine_id'] as String,
      sensorType: json['sensor_type'] as String,
      sensorValue: json['sensor_value'] as String?,
      sensorStatus: json['sensor_status'] as String? ?? 'inactive',
      recordedAt: DateTime.parse(json['recorded_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_id': machineId,
      'sensor_type': sensorType,
      'sensor_value': sensorValue,
      'sensor_status': sensorStatus,
      'recorded_at': recordedAt.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'SensorLog(id: $id, type: $sensorType, status: $sensorStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensorLog &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
