import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

class BinCard extends StatelessWidget {
  final String category;
  final int fillPercentage;
  final String binStatus; // 'normal', 'almost_full', 'full'
  final String lastEmptiedText;
  final VoidCallback? onMarkEmptied;
  final bool isDemoData;

  const BinCard({
    super.key,
    required this.category,
    required this.fillPercentage,
    required this.binStatus,
    required this.lastEmptiedText,
    this.onMarkEmptied,
    this.isDemoData = false,
  });

  Color get _statusColor {
    switch (binStatus) {
      case 'full':
        return AppColors.error;
      case 'almost_full':
        return AppColors.warning;
      default:
        return AppColors.secondary;
    }
  }

  Color get _iconContainerColor {
    switch (binStatus) {
      case 'full':
        return AppColors.errorContainer;
      case 'almost_full':
        return AppColors.warningContainer;
      default:
        return AppColors.primaryContainer;
    }
  }

  Color get _iconColor {
    switch (binStatus) {
      case 'full':
        return AppColors.onErrorContainer;
      case 'almost_full':
        return AppColors.onWarningContainer;
      default:
        return AppColors.primary;
    }
  }

  Color get _badgeColor {
    switch (binStatus) {
      case 'full':
        return AppColors.errorContainer;
      case 'almost_full':
        return AppColors.warningContainer;
      default:
        return AppColors.primaryContainer;
    }
  }

  Color get _badgeTextColor {
    switch (binStatus) {
      case 'full':
        return AppColors.onErrorContainer;
      case 'almost_full':
        return AppColors.onWarningContainer;
      default:
        return AppColors.primary;
    }
  }

  String get _statusLabel {
    switch (binStatus) {
      case 'full':
        return 'Full';
      case 'almost_full':
        return 'Almost Full';
      default:
        return 'Normal';
    }
  }

  IconData get _binIcon {
    switch (category.toLowerCase()) {
      case 'metal':
        return Icons.settings;
      case 'plastic':
        return Icons.local_drink_outlined;
      case 'paper':
        return Icons.description_outlined;
      case 'organic':
        return Icons.eco_outlined;
      default:
        return Icons.delete_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _iconContainerColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _binIcon,
                    size: 22,
                    color: _iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$category Bin',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Last emptied: $lastEmptiedText',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$fillPercentage%',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _statusColor,
                  ),
                ),
              ],
            ),
          ),
          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fillPercentage / 100,
                minHeight: 8,
                backgroundColor: AppColors.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(_statusColor),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Footer
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _badgeTextColor,
                    ),
                  ),
                ),
                // Mark as Emptied button
                _buildEmptiedButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptiedButton() {
    Color bgColor;
    Color textColor;

    switch (binStatus) {
      case 'full':
        bgColor = AppColors.primary;
        textColor = AppColors.onPrimary;
        break;
      case 'almost_full':
        bgColor = AppColors.primaryContainer;
        textColor = AppColors.primary;
        break;
      default:
        bgColor = AppColors.surfaceContainerLow;
        textColor = AppColors.onSurfaceVariant;
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onMarkEmptied,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            'Mark as Emptied',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
