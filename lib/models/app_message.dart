// ignore_for_file: constant_identifier_names
import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

/// Message types supported across EcoSort AI for alerts, status, and feedback.
enum AppMessageType {
  success,
  info,
  warning,
  error,
  offline,
  loading,
  empty,
  authentication,
  ai_fallback,
  data_stale,
  validation,
  rate_limit,
}

/// Message types specifically for the AI Assistant chat thread.
enum AiChatMessageType {
  text,
  loading,
  system,
  error,
  warning,
  data_summary_card,
  suggested_question,
  fallback_response,
}

/// Central message model supporting UI alerts, status displays, and AI interactions.
class AppMessage {
  final String id;
  final AppMessageType type;
  final String title;
  final String message;
  final DateTime timestamp;
  final VoidCallback? retryAction;
  final String? details;
  final AiChatMessageType chatType;
  final bool isUser;
  final Map<String, dynamic>? metadata;

  const AppMessage({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    this.retryAction,
    this.details,
    this.chatType = AiChatMessageType.text,
    this.isUser = false,
    this.metadata,
  });

  /// Factory constructor for quick creation of standard messages
  factory AppMessage.create({
    required AppMessageType type,
    required String title,
    required String message,
    VoidCallback? retryAction,
    String? details,
    AiChatMessageType chatType = AiChatMessageType.text,
    bool isUser = false,
    Map<String, dynamic>? metadata,
  }) {
    return AppMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      title: title,
      message: message,
      timestamp: DateTime.now(),
      retryAction: retryAction,
      details: details,
      chatType: chatType,
      isUser: isUser,
      metadata: metadata,
    );
  }

  /// Returns the corresponding semantic icon for accessibility and visual display.
  IconData get icon {
    switch (type) {
      case AppMessageType.success:
        return Icons.check_circle_outline;
      case AppMessageType.info:
        return Icons.info_outline;
      case AppMessageType.warning:
      case AppMessageType.data_stale:
        return Icons.warning_amber_rounded;
      case AppMessageType.error:
      case AppMessageType.validation:
        return Icons.error_outline;
      case AppMessageType.offline:
        return Icons.wifi_off_rounded;
      case AppMessageType.loading:
        return Icons.sync;
      case AppMessageType.empty:
        return Icons.inbox_outlined;
      case AppMessageType.authentication:
        return Icons.lock_outline;
      case AppMessageType.ai_fallback:
        return Icons.smart_toy_outlined;
      case AppMessageType.rate_limit:
        return Icons.hourglass_empty_rounded;
    }
  }

  /// Returns the primary color for visual indicators.
  Color get color {
    switch (type) {
      case AppMessageType.success:
        return AppColors.secondary;
      case AppMessageType.info:
      case AppMessageType.loading:
        return AppColors.primary;
      case AppMessageType.warning:
      case AppMessageType.data_stale:
      case AppMessageType.rate_limit:
        return AppColors.warning;
      case AppMessageType.error:
      case AppMessageType.validation:
        return AppColors.error;
      case AppMessageType.offline:
      case AppMessageType.empty:
        return AppColors.onSurfaceVariant;
      case AppMessageType.authentication:
      case AppMessageType.ai_fallback:
        return AppColors.primary;
    }
  }

  /// Returns background container color for notification banners and cards.
  Color get containerColor {
    switch (type) {
      case AppMessageType.success:
      case AppMessageType.info:
      case AppMessageType.ai_fallback:
        return AppColors.primaryContainer;
      case AppMessageType.warning:
      case AppMessageType.data_stale:
      case AppMessageType.rate_limit:
        return AppColors.warningContainer;
      case AppMessageType.error:
      case AppMessageType.validation:
        return AppColors.errorContainer;
      case AppMessageType.offline:
      case AppMessageType.empty:
      case AppMessageType.loading:
      case AppMessageType.authentication:
        return AppColors.surfaceContainerLow;
    }
  }

  /// Accessible label describing the message type without relying solely on color.
  String get accessibilityLabel {
    switch (type) {
      case AppMessageType.success:
        return 'Success';
      case AppMessageType.info:
        return 'Information';
      case AppMessageType.warning:
        return 'Warning';
      case AppMessageType.error:
        return 'Error';
      case AppMessageType.offline:
        return 'Offline Alert';
      case AppMessageType.loading:
        return 'In Progress';
      case AppMessageType.empty:
        return 'No Data';
      case AppMessageType.authentication:
        return 'Authentication Required';
      case AppMessageType.ai_fallback:
        return 'Predefined Educational Answer (Offline)';
      case AppMessageType.data_stale:
        return 'Cached Stale Data';
      case AppMessageType.validation:
        return 'Validation Issue';
      case AppMessageType.rate_limit:
        return 'Rate Limit Encountered';
    }
  }
}
