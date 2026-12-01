import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/models/bin_status.dart';
import 'package:ecosort_ai/services/bin_service.dart';
import 'package:ecosort_ai/widgets/app_message_banner.dart';
import 'package:ecosort_ai/widgets/app_top_bar.dart';

class BinManagementScreen extends StatefulWidget {
  final bool simulateOffline;

  const BinManagementScreen({
    super.key,
    this.simulateOffline = false,
  });

  @override
  State<BinManagementScreen> createState() => _BinManagementScreenState();
}

class _BinManagementScreenState extends State<BinManagementScreen> {
  List<BinStatus> _bins = [];
  bool _isLoading = true;
  bool _isStale = false;
  AppMessage? _statusBanner;

  @override
  void initState() {
    super.initState();
    _loadBins();
  }

  Future<void> _loadBins() async {
    final result = await BinService.fetchAllWithStatus(
      simulateNetworkError: widget.simulateOffline,
    );
    if (mounted) {
      AppMessage? banner;
      if (result.isStale) {
        banner = AppMessage.create(
          type: AppMessageType.data_stale,
          title: 'Cached Bin Status (Offline)',
          message:
              'Showing cached bin levels from ${result.fetchedAt.hour}:${result.fetchedAt.minute.toString().padLeft(2, '0')}. Write actions are disabled.',
          retryAction: _loadBins,
        );
      } else if (result.isDemoData) {
        banner = AppMessage.create(
          type: AppMessageType.info,
          title: 'Demonstration Bin Data',
          message:
              'Hardware ultrasonic fill-level sensors are not installed. Displaying sample preview percentages.',
        );
      }
      setState(() {
        _bins = List<BinStatus>.from(result.data);
        _isStale = result.isStale;
        _statusBanner = banner;
        _isLoading = false;
      });
    }
  }

  int get _normalCount =>
      _bins.where((b) => b.binStatus == 'normal').length;

  int get _almostFullCount =>
      _bins.where((b) => b.binStatus == 'almost_full').length;

  int get _fullCount =>
      _bins.where((b) => b.binStatus == 'full').length;

  void _confirmEmptyBin(BinStatus bin) {
    final categoryName =
        '${bin.wasteCategory[0].toUpperCase()}${bin.wasteCategory.substring(1)} Bin';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Confirm Bin Emptied',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          content: Text(
            'Reset fill level to 0% and log collection for $categoryName?',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                try {
                  final updated = await BinService.markAsEmptied(bin.id);
                  if (mounted) {
                    setState(() {
                      final index = _bins.indexWhere((b) => b.id == bin.id);
                      if (index != -1) {
                        _bins[index] = updated;
                      }
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$categoryName marked as emptied (0%).'),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to update bin status. Please retry.'),
                        backgroundColor: AppColors.error,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text('Confirm Empty'),
            ),
          ],
        );
      },
    );
  }

  String _formatLastEmptied(BinStatus bin) {
    if (bin.lastEmptiedAt == null) {
      if (bin.wasteCategory == 'metal') return 'Yesterday, 06:15 PM';
      if (bin.wasteCategory == 'plastic') return 'Today, 07:30 AM';
      if (bin.wasteCategory == 'paper') return 'Yesterday, 04:00 PM';
      return '2 days ago';
    }
    final diff = DateTime.now().difference(bin.lastEmptiedAt!);
    if (diff.inMinutes < 60) {
      return 'Just now (${diff.inMinutes}m ago)';
    } else if (diff.inHours < 24) {
      return 'Today, ${bin.lastEmptiedAt!.hour}:${bin.lastEmptiedAt!.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday, ${bin.lastEmptiedAt!.hour}:${bin.lastEmptiedAt!.minute.toString().padLeft(2, '0')}';
    } else {
      return '${diff.inDays} days ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(
        title: 'Bin Management',
        subtitle: '4 Collection Bins · ECO-001',
        unreadCount: 3,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: _loadBins,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_statusBanner != null) ...[
                        AppMessageBanner(message: _statusBanner!),
                        const SizedBox(height: 14),
                      ],
                      // Status Summary Strip
                      _buildStatusSummaryStrip(),
                      const SizedBox(height: 18),

                      // Four Bin Cards
                      Column(
                        children: _bins.map((bin) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _buildBinCard(bin),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStatusSummaryStrip() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            count: _normalCount.toString(),
            label: 'Normal',
            textColor: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            count: _almostFullCount.toString(),
            label: 'Almost Full',
            textColor: AppColors.onWarningContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            count: _fullCount.toString(),
            label: 'Full',
            textColor: AppColors.onErrorContainer,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String count,
    required String label,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBinCard(BinStatus bin) {
    final categoryName =
        '${bin.wasteCategory[0].toUpperCase()}${bin.wasteCategory.substring(1)} Bin';
    final percentage = bin.fillPercentage;

    Color iconBgColor;
    Color iconColor;
    Color percentageColor;
    Color barColor;
    Color badgeBgColor;
    Color badgeTextColor;
    String badgeText;
    Color buttonBgColor;
    Color buttonTextColor;

    if (bin.binStatus == 'full') {
      iconBgColor = AppColors.errorContainer;
      iconColor = AppColors.onErrorContainer;
      percentageColor = AppColors.onErrorContainer;
      barColor = AppColors.error;
      badgeBgColor = AppColors.errorContainer;
      badgeTextColor = AppColors.onErrorContainer;
      badgeText = 'Full';
      buttonBgColor = AppColors.primary;
      buttonTextColor = AppColors.onPrimary;
    } else if (bin.binStatus == 'almost_full') {
      iconBgColor = AppColors.warningContainer;
      iconColor = AppColors.onWarningContainer;
      percentageColor = AppColors.onWarningContainer;
      barColor = AppColors.warning;
      badgeBgColor = AppColors.warningContainer;
      badgeTextColor = AppColors.onWarningContainer;
      badgeText = 'Almost Full';
      buttonBgColor = AppColors.primaryContainer;
      buttonTextColor = AppColors.onPrimaryContainer;
    } else {
      iconBgColor = AppColors.primaryContainer;
      iconColor = AppColors.primary;
      percentageColor = AppColors.primary;
      barColor = AppColors.secondary;
      badgeBgColor = AppColors.primaryContainer;
      badgeTextColor = AppColors.onPrimaryContainer;
      badgeText = 'Normal';
      buttonBgColor = AppColors.surfaceContainerLow;
      buttonTextColor = AppColors.onSurface;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.delete, color: iconColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Last emptied: ${_formatLastEmptied(bin)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: percentageColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: percentage / 100.0,
              minHeight: 8,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeTextColor,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: _isStale ? null : () => _confirmEmptyBin(bin),
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonBgColor,
                  foregroundColor: buttonTextColor,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  'Mark as Emptied',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
