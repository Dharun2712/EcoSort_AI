import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

class WasteCategoryCard extends StatelessWidget {
  final String categoryName;
  final String description;
  final IconData icon;
  final Color categoryColor;
  final int totalItems;
  final int dailyCount;
  final int weeklyCount;
  final int monthlyCount;
  final VoidCallback? onTap;

  const WasteCategoryCard({
    super.key,
    required this.categoryName,
    required this.description,
    required this.icon,
    required this.categoryColor,
    required this.totalItems,
    required this.dailyCount,
    required this.weeklyCount,
    required this.monthlyCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Column(
          children: [
            // Header row: icon + name/desc + total count
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: categoryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      totalItems.toString(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const Text(
                      'total',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Divider
            const Divider(color: AppColors.outlineVariant, height: 1),
            const SizedBox(height: 16),
            // 3-column stats grid
            Row(
              children: [
                _buildStatColumn('Daily', dailyCount),
                _buildVerticalDivider(),
                _buildStatColumn('Weekly', weeklyCount),
                _buildVerticalDivider(),
                _buildStatColumn('Monthly', monthlyCount),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, int count) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: categoryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: AppColors.outlineVariant,
    );
  }
}
