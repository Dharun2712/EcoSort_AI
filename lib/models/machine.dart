class Machine {
  final String id;
  final String machineCode;
  final String machineName;

  /// Connection status: 'online', 'offline', or 'error'.
  final String connectionStatus;
  final String? location;
  final DateTime? lastSeen;
  final DateTime createdAt;

  const Machine({
    required this.id,
    required this.machineCode,
    required this.machineName,
    required this.connectionStatus,
    this.location,
    this.lastSeen,
    required this.createdAt,
  });

  factory Machine.fromJson(Map<String, dynamic> json) {
    return Machine(
      id: json['id'] as String,
      machineCode: json['machine_code'] as String,
      machineName: json['machine_name'] as String,
      connectionStatus: json['connection_status'] as String? ?? 'offline',
      location: json['location'] as String?,
      lastSeen: json['last_seen'] != null
          ? DateTime.parse(json['last_seen'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_code': machineCode,
      'machine_name': machineName,
      'connection_status': connectionStatus,
      'location': location,
      'last_seen': lastSeen?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  Machine copyWith({
    String? id,
    String? machineCode,
    String? machineName,
    String? connectionStatus,
    String? location,
    DateTime? lastSeen,
    DateTime? createdAt,
  }) {
    return Machine(
      id: id ?? this.id,
      machineCode: machineCode ?? this.machineCode,
      machineName: machineName ?? this.machineName,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      location: location ?? this.location,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'Machine(id: $id, machineCode: $machineCode, status: $connectionStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Machine && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
