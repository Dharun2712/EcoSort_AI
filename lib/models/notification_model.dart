import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;

  /// Notification type: 'bin_alert', 'machine_offline', 'sorting_activity', or 'system'.
  final String notificationType;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.notificationType,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      notificationType: json['notification_type'] as String? ?? 'system',
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'notification_type': notificationType,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    String? notificationType,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      notificationType: notificationType ?? this.notificationType,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Returns the appropriate icon based on the notification type.
  IconData get icon {
    switch (notificationType.toLowerCase()) {
      case 'bin_alert':
        return Icons.delete_outline_rounded;
      case 'machine_offline':
        return Icons.power_off_rounded;
      case 'sorting_activity':
        return Icons.swap_vert_rounded;
      case 'system':
      default:
        return Icons.info_outline_rounded;
    }
  }

  /// Returns the appropriate icon color based on the notification type.
  Color get iconColor {
    switch (notificationType.toLowerCase()) {
      case 'bin_alert':
        return AppColors.warning;
      case 'machine_offline':
        return AppColors.error;
      case 'sorting_activity':
        return AppColors.secondary;
      case 'system':
      default:
        return AppColors.primary;
    }
  }

  @override
  String toString() =>
      'NotificationModel(id: $id, type: $notificationType, read: $isRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
