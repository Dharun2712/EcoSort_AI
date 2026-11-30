import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

class DemoDataBanner extends StatelessWidget {
  const DemoDataBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_sync_outlined,
            size: 18,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sample Preview · Ready for Supabase',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
          const Text(
            'v1.0.0',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
