import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class BinStatus {
  final String id;
  final String machineId;
  final String wasteCategory;
  final int fillPercentage;

  /// Bin status: 'normal', 'almost_full', or 'full'.
  final String binStatus;
  final DateTime? lastEmptiedAt;
  final DateTime updatedAt;
  final bool isDemoData;

  const BinStatus({
    required this.id,
    required this.machineId,
    required this.wasteCategory,
    required this.fillPercentage,
    required this.binStatus,
    this.lastEmptiedAt,
    required this.updatedAt,
    this.isDemoData = false,
  });

  factory BinStatus.fromJson(Map<String, dynamic> json) {
    return BinStatus(
      id: json['id'] as String,
      machineId: json['machine_id'] as String,
      wasteCategory: json['waste_category'] as String,
      fillPercentage: json['fill_percentage'] as int? ?? 0,
      binStatus: json['bin_status'] as String? ?? 'normal',
      lastEmptiedAt: json['last_emptied_at'] != null
          ? DateTime.parse(json['last_emptied_at'] as String)
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      isDemoData: json['is_demo_data'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'machine_id': machineId,
      'waste_category': wasteCategory,
      'fill_percentage': fillPercentage,
      'bin_status': binStatus,
      'last_emptied_at': lastEmptiedAt?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_demo_data': isDemoData,
    };
  }

  BinStatus copyWith({
    String? id,
    String? machineId,
    String? wasteCategory,
    int? fillPercentage,
    String? binStatus,
    DateTime? lastEmptiedAt,
    DateTime? updatedAt,
    bool? isDemoData,
  }) {
    return BinStatus(
      id: id ?? this.id,
      machineId: machineId ?? this.machineId,
      wasteCategory: wasteCategory ?? this.wasteCategory,
      fillPercentage: fillPercentage ?? this.fillPercentage,
      binStatus: binStatus ?? this.binStatus,
      lastEmptiedAt: lastEmptiedAt ?? this.lastEmptiedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }

  /// Returns a color representing the current bin status.
  Color get statusColor {
    switch (binStatus.toLowerCase()) {
      case 'full':
        return AppColors.error;
      case 'almost_full':
        return AppColors.warning;
      case 'normal':
      default:
        return AppColors.secondary;
    }
  }

  /// Returns a human-readable label for the current bin status.
  String get statusLabel {
    switch (binStatus.toLowerCase()) {
      case 'full':
        return 'Full';
      case 'almost_full':
        return 'Almost Full';
      case 'normal':
      default:
        return 'Normal';
    }
  }

  /// Returns a color for use in progress indicators based on fill percentage.
  Color get progressColor {
    if (fillPercentage >= 90) {
      return AppColors.error;
    } else if (fillPercentage >= 75) {
      return AppColors.warning;
    } else {
      return AppColors.secondary;
    }
  }

  @override
  String toString() =>
      'BinStatus(id: $id, category: $wasteCategory, fill: $fillPercentage%, status: $binStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BinStatus && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
