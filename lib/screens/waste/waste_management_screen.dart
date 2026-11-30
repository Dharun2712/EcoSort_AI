import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/waste_record.dart';
import 'package:ecosort_ai/widgets/app_top_bar.dart';

class WasteManagementScreen extends StatefulWidget {
  const WasteManagementScreen({super.key});

  @override
  State<WasteManagementScreen> createState() => _WasteManagementScreenState();
}

class _WasteManagementScreenState extends State<WasteManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'all'; // all, metal, plastic, paper, organic
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> _categories = [
    {
      'key': 'metal',
      'name': 'Metal',
      'description': 'Inductive proximity sorted',
      'icon': Icons.build_outlined,
      'color': AppColors.categoryMetal,
      'total': 264,
      'daily': 18,
      'weekly': 112,
      'monthly': 264,
    },
    {
      'key': 'plastic',
      'name': 'Plastic',
      'description': 'Colour & dry sensor sorted',
      'icon': Icons.local_drink_outlined,
      'color': AppColors.categoryPlastic,
      'total': 482,
      'daily': 41,
      'weekly': 219,
      'monthly': 482,
    },
    {
      'key': 'paper',
      'name': 'Paper',
      'description': 'Dry cellulose sorted',
      'icon': Icons.description_outlined,
      'color': AppColors.categoryPaper,
      'total': 391,
      'daily': 29,
      'weekly': 168,
      'monthly': 391,
    },
    {
      'key': 'organic',
      'name': 'Organic',
      'description': 'Capacitive moisture sorted',
      'icon': Icons.compost,
      'color': AppColors.categoryOrganic,
      'total': 291,
      'daily': 24,
      'weekly': 134,
      'monthly': 291,
    },
  ];

  List<Map<String, dynamic>> get _filteredCategories {
    return _categories.where((cat) {
      final matchesFilter = _activeFilter == 'all' || cat['key'] == _activeFilter;
      final matchesSearch = _searchQuery.isEmpty ||
          (cat['name'] as String).toLowerCase().contains(_searchQuery) ||
          (cat['description'] as String).toLowerCase().contains(_searchQuery);
      return matchesFilter && matchesSearch;
    }).toList();
  }

  void _showCategoryDetails(Map<String, dynamic> category) {
    final catKey = category['key'] as String;
    final filteredRecords = MockData.wasteRecords
        .where((r) => r.wasteCategory.toLowerCase() == catKey)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: (category['color'] as Color).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              category['icon'] as IconData,
                              color: category['color'] as Color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${category['name']} Details',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${category['description']} · ECO-001',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Recent Detection Logs',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filteredRecords.isEmpty
                        ? const Center(
                            child: Text(
                              'No recent records for this category.',
                              style: TextStyle(color: AppColors.onSurfaceVariant),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: filteredRecords.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              color: AppColors.outlineVariant,
                            ),
                            itemBuilder: (context, index) {
                              final item = filteredRecords[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: (category['color'] as Color)
                                      .withValues(alpha: 0.15),
                                  child: Icon(
                                    category['icon'] as IconData,
                                    size: 16,
                                    color: category['color'] as Color,
                                  ),
                                ),
                                title: Text(
                                  item.itemDescription ?? 'Detected item',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Qty: ${item.quantity} · ${item.detectedAt.hour}:${item.detectedAt.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: item.classificationStatus == 'success'
                                        ? AppColors.primaryContainer
                                        : AppColors.errorContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.classificationStatus ?? 'unknown',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: item.classificationStatus == 'success'
                                          ? AppColors.onPrimaryContainer
                                          : AppColors.onErrorContainer,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAllHistoryModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Waste Transaction History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Recorded detections & sorting results · ECO-001',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: MockData.wasteRecords.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: AppColors.outlineVariant,
                      ),
                      itemBuilder: (context, index) {
                        final WasteRecord record = MockData.wasteRecords[index];
                        final catColor =
                            AppColors.getCategoryColor(record.wasteCategory);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 4),
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _getCategoryIcon(record.wasteCategory),
                              color: catColor,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            record.itemDescription ?? 'Waste item',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            '${record.wasteCategory.toUpperCase()} · ${record.detectedAt.hour}:${record.detectedAt.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: record.classificationStatus == 'success'
                                  ? AppColors.primaryContainer
                                  : AppColors.errorContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              record.classificationStatus == 'success'
                                  ? 'Success'
                                  : 'Failed',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: record.classificationStatus == 'success'
                                    ? AppColors.onPrimaryContainer
                                    : AppColors.onErrorContainer,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'metal':
        return Icons.build_outlined;
      case 'plastic':
        return Icons.local_drink_outlined;
      case 'paper':
        return Icons.description_outlined;
      case 'organic':
        return Icons.compost;
      default:
        return Icons.recycling;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(
        title: 'Waste Management',
        subtitle: 'Segregated Categories · ECO-001',
        unreadCount: 3,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              _buildSearchBar(),
              const SizedBox(height: 12),

              // Filter Chips
              _buildFilterChips(),
              const SizedBox(height: 18),

              // Categories List
              if (_filteredCategories.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: const Text(
                    'No waste categories match your search.',
                    style: TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                )
              else
                Column(
                  children: _filteredCategories.map((category) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildCategoryCard(category),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 10),

              // Waste History Link Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _showAllHistoryModal,
                  icon: const Icon(Icons.history, size: 20),
                  label: const Text(
                    'View Waste Transaction History',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryContainer,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.onSurfaceVariant, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search category (Metal, Plastic, Paper, Organic)...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.onSurface,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () => _searchController.clear(),
              child: const Icon(Icons.clear, size: 18, color: AppColors.onSurfaceVariant),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = ['all', 'metal', 'plastic', 'paper', 'organic'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _activeFilter == filter;
          final label = filter == 'all'
              ? 'All'
              : filter[0].toUpperCase() + filter.substring(1);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() => _activeFilter = filter);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    final Color catColor = category['color'] as Color;

    return InkWell(
      onTap: () => _showCategoryDetails(category),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Column(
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
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        category['icon'] as IconData,
                        color: catColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category['name'] as String,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category['description'] as String,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      category['total'].toString(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const Text(
                      'Total items',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  _buildStatColumn('Daily', category['daily'].toString()),
                  _buildStatColumn('Weekly', category['weekly'].toString()),
                  _buildStatColumn('Monthly', category['monthly'].toString()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
