import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/models/app_message.dart';

/// Accessible banner widget displaying an [AppMessage] with semantic icon,
/// label, title, message, optional details, and optional retry action.
class AppMessageBanner extends StatelessWidget {
  final AppMessage message;
  final VoidCallback? onDismiss;

  const AppMessageBanner({
    super.key,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${message.accessibilityLabel}: ${message.title}. ${message.message}',
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.containerColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: message.color.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              message.icon,
              size: 20,
              color: message.color,
              semanticLabel: message.accessibilityLabel,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          message.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        message.accessibilityLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: message.color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.message,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                  if (message.retryAction != null) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: message.retryAction,
                      icon: const Icon(Icons.refresh, size: 14),
                      label: const Text('Retry', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                icon: const Icon(Icons.close, size: 16),
                color: AppColors.onSurfaceVariant,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: onDismiss,
              ),
          ],
        ),
      ),
    );
  }
}
