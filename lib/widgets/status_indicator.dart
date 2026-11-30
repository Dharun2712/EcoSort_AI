import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

class StatusIndicator extends StatelessWidget {
  final String status; // 'online', 'offline', 'error'
  final String? customLabel;

  const StatusIndicator({
    super.key,
    required this.status,
    this.customLabel,
  });

  Color get _dotColor {
    switch (status.toLowerCase()) {
      case 'online':
        return AppColors.secondary;
      case 'error':
        return AppColors.error;
      case 'offline':
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  String get _defaultLabel {
    switch (status.toLowerCase()) {
      case 'online':
        return 'Online';
      case 'error':
        return 'Error';
      case 'offline':
      default:
        return 'Offline';
    }
  }

  Color get _containerColor {
    switch (status.toLowerCase()) {
      case 'online':
        return AppColors.primaryContainer;
      case 'error':
        return AppColors.errorContainer;
      case 'offline':
      default:
        return AppColors.surfaceContainerHigh;
    }
  }

  Color get _textColor {
    switch (status.toLowerCase()) {
      case 'online':
        return AppColors.primary;
      case 'error':
        return AppColors.onErrorContainer;
      case 'offline':
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _containerColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            customLabel ?? _defaultLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
        ],
      ),
    );
  }
}
