import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/models/bin_status.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/models/sorting_log.dart';
import 'package:ecosort_ai/models/user_profile.dart';
import 'package:ecosort_ai/screens/ai_assistant/ai_assistant_screen.dart';
import 'package:ecosort_ai/screens/analytics/analytics_screen.dart';
import 'package:ecosort_ai/screens/auth/login_screen.dart';
import 'package:ecosort_ai/services/auth_service.dart';
import 'package:ecosort_ai/services/bin_service.dart';
import 'package:ecosort_ai/services/machine_service.dart';
import 'package:ecosort_ai/services/notification_service.dart';
import 'package:ecosort_ai/services/supabase_service.dart';
import 'package:ecosort_ai/services/waste_service.dart';
import 'package:ecosort_ai/widgets/app_message_banner.dart';
import 'package:ecosort_ai/widgets/app_top_bar.dart';
import 'package:ecosort_ai/widgets/status_indicator.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int index)? onNavigateTab;
  final bool simulateError;

  const DashboardScreen({
    super.key,
    this.onNavigateTab,
    this.simulateError = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isDemoData = false;
  bool _isStale = false;
  bool _isUnauthenticated = false;
  String? _errorMessage;
  DateTime? _lastSyncedAt;

  UserProfile? _profile;
  Machine? _machine;
  MachineHealthState? _machineHealth;
  WasteDashboardStats _wasteStats = WasteDashboardStats.empty();
  List<BinStatus> _bins = [];
  List<SortingLog> _sortingLogs = [];
  int _unreadNotifications = 0;

  RealtimeChannel? _realtimeChannel;
  Timer? _realtimeDebounce;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _setupRealtimeSubscription();
  }

  @override
  void dispose() {
    _realtimeDebounce?.cancel();
    if (_realtimeChannel != null && SupabaseService.isInitialized) {
      SupabaseService.client.removeChannel(_realtimeChannel!);
    }
    super.dispose();
  }

  void _setupRealtimeSubscription() {
    if (!SupabaseService.isInitialized ||
        SupabaseService.client.auth.currentUser == null) {
      return;
    }

    try {
      final client = SupabaseService.client;
      _realtimeChannel = client
          .channel('dashboard_realtime_${client.auth.currentUser!.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'machines',
            callback: (_) => _scheduleRealtimeRefresh(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'waste_records',
            callback: (_) => _scheduleRealtimeRefresh(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'bin_status',
            callback: (_) => _scheduleRealtimeRefresh(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'sorting_logs',
            callback: (_) => _scheduleRealtimeRefresh(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'notifications',
            callback: (_) => _scheduleRealtimeRefresh(),
          )
          .subscribe();
    } catch (_) {
      // Realtime optional fallback: manual refresh remains functional
    }
  }

  void _scheduleRealtimeRefresh() {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        _loadDashboardData(isRefresh: true);
      }
    });
  }

  Future<void> _loadDashboardData({bool isRefresh = false}) async {
    if (isRefresh && mounted) {
      setState(() => _isRefreshing = true);
    }

    if (widget.simulateError) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _isStale = true;
          _errorMessage =
              'Unable to reach Supabase backend. Check your connection and retry.';
        });
      }
      return;
    }

    // Enforce authentication when Supabase is active
    if (SupabaseService.isInitialized &&
        SupabaseService.client.auth.currentUser == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _isUnauthenticated = true;
          _errorMessage = 'Please sign in to access your EcoSort AI dashboard.';
        });
      }
      return;
    }

    try {
      final profileFuture = AuthService.fetchCurrentProfile();
      final machineFuture = MachineService.fetchMachineWithStatus();
      final unreadFuture = NotificationService.getUnreadCount();

      final profile = await profileFuture;
      final machineRes = await machineFuture;
      final unreadCount = await unreadFuture;

      final machine = machineRes.data;
      final machineId = machine?.id;

      final statsRes = await WasteService.fetchDashboardStats(machineId: machineId);
      final binsRes = await BinService.fetchAllWithStatus(machineId: machineId);
      final logsRes = await WasteService.fetchRecentSortingLogs(
        machineId: machineId,
        limit: 5,
      );

      final anyStale = machineRes.isStale ||
          statsRes.isStale ||
          binsRes.isStale ||
          logsRes.isStale;
      final anyDemo = machineRes.isDemoData ||
          statsRes.isDemoData ||
          binsRes.isDemoData ||
          logsRes.isDemoData;

      final firstError = machineRes.error?.message ??
          statsRes.error?.message ??
          binsRes.error?.message ??
          logsRes.error?.message;

      if (mounted) {
        setState(() {
          _profile = profile;
          _machine = machine;
          _machineHealth = machine != null
              ? MachineService.evaluateHealth(machine)
              : null;
          _wasteStats = statsRes.data;
          _bins = binsRes.data;
          _sortingLogs = logsRes.data;
          _unreadNotifications = unreadCount;
          _isDemoData = anyDemo;
          _isStale = anyStale;
          _isUnauthenticated = false;
          _errorMessage = anyStale ? firstError : null;
          _lastSyncedAt = DateTime.now();
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _isStale = true;
          _errorMessage =
              'Failed to load dashboard data from Supabase. Tap Retry to try again.';
        });
      }
    }
  }

  Future<void> _refreshUnreadOnly() async {
    final count = await NotificationService.getUnreadCount();
    if (mounted) {
      setState(() => _unreadNotifications = count);
    }
  }

  String _formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'No heartbeat';
    final diff = DateTime.now().difference(lastSeen);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hrs ago';
    return DateFormat('MMM d, hh:mm a').format(lastSeen.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _profile?.fullName ?? AuthService.userName;
    final firstName = displayName.trim().isNotEmpty
        ? displayName.trim().split(' ').first
        : 'Admin';
    final greeting = 'Good Morning, $firstName';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: greeting,
        subtitle: _profile?.email.isNotEmpty == true
            ? _profile!.email
            : 'Welcome to EcoSort AI',
        unreadCount: _unreadNotifications,
        onNotificationReturned: _refreshUnreadOnly,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 12),
                    Text(
                      'Syncing telemetry with Supabase...',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            : _isUnauthenticated
                ? _buildUnauthenticatedState(context)
                : RefreshIndicator(
                    onRefresh: () => _loadDashboardData(isRefresh: true),
                    color: AppColors.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isRefreshing)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: LinearProgressIndicator(
                                color: AppColors.primary,
                                backgroundColor: AppColors.primaryContainer,
                                minHeight: 2,
                              ),
                            ),

                          // Status / Demo / Error Banner
                          _buildStatusBanner(),
                          const SizedBox(height: 20),

                          // Machine Overview Card
                          _buildMachineOverviewCard(),
                          const SizedBox(height: 24),

                          // Collection Overview
                          _buildCollectionOverview(context),
                          const SizedBox(height: 24),

                          // Bin Capacity Section
                          _buildBinCapacitySection(),
                          const SizedBox(height: 24),

                          // Quick Actions
                          _buildQuickActions(context),
                          const SizedBox(height: 24),

                          // Recent Activity
                          _buildRecentActivity(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildUnauthenticatedState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppMessageBanner(
              message: AppMessage.create(
                type: AppMessageType.authentication,
                title: 'Authentication Required',
                message: _errorMessage ?? 'Please sign in to view your machine telemetry.',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
              ),
              child: const Text('Go to Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    if (_isStale || _errorMessage != null) {
      return AppMessageBanner(
        message: AppMessage.create(
          type: AppMessageType.data_stale,
          title: 'Sync Issue · Showing Cached Data',
          message: _errorMessage ?? 'Unable to reach Supabase backend.',
          retryAction: () => _loadDashboardData(isRefresh: true),
        ),
      );
    }

    if (_isDemoData) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warningContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(Icons.science_outlined, size: 18, color: AppColors.onWarningContainer),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo Mode · Sample Preview Data',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onWarningContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'DEMO',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
                color: AppColors.onWarningContainer,
              ),
            ),
          ],
        ),
      );
    }

    final syncText = _lastSyncedAt != null
        ? DateFormat('hh:mm:ss a').format(_lastSyncedAt!)
        : 'Just now';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Row(
              children: [
                Icon(Icons.cloud_done_outlined, size: 18, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Supabase Connected · Live Sync',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            syncText,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMachineOverviewCard() {
    final machine = _machine;
    if (machine == null) {
      return AppMessageBanner(
        message: AppMessage.create(
          type: AppMessageType.empty,
          title: 'No Machine Registered',
          message:
              'No EcoSort machine is assigned to your account yet. Seed or register a machine in Supabase to view live telemetry.',
          retryAction: () => _loadDashboardData(isRefresh: true),
        ),
      );
    }

    final effectiveStatus =
        _machineHealth?.machine.connectionStatus ?? machine.connectionStatus;
    final lastUpdatedText = _formatLastSeen(machine.lastSeen);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.precision_manufacturing,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            machine.machineName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            machine.location ?? machine.machineCode,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              StatusIndicator(status: effectiveStatus),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Controller',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${machine.machineCode} · ESP32-S3',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'monospace',
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Last Updated',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lastUpdatedText,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'monospace',
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionOverview(BuildContext context) {
    final numberFormat = NumberFormat('#,##0');
    final counts = _wasteStats.categoryCounts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Collection Overview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              _isDemoData ? 'Demo Preview' : 'Recorded Data',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Total Waste Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Waste Items Collected',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      numberFormat.format(_wasteStats.totalCount),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${_wasteStats.todayCount} items today across ${_bins.length} bins',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.recycling,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 4 Category Grid Cards
        Row(
          children: [
            Expanded(
              child: _buildCategoryStatMiniCard(
                category: 'Plastic',
                count: numberFormat.format(counts['plastic'] ?? 0),
                icon: Icons.local_drink_outlined,
                iconColor: AppColors.categoryPlastic,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCategoryStatMiniCard(
                category: 'Metal',
                count: numberFormat.format(counts['metal'] ?? 0),
                icon: Icons.build_outlined,
                iconColor: AppColors.categoryMetal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildCategoryStatMiniCard(
                category: 'Paper',
                count: numberFormat.format(counts['paper'] ?? 0),
                icon: Icons.description_outlined,
                iconColor: AppColors.categoryPaper,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCategoryStatMiniCard(
                category: 'Organic',
                count: numberFormat.format(counts['organic'] ?? 0),
                icon: Icons.compost,
                iconColor: AppColors.categoryOrganic,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryStatMiniCard({
    required String category,
    required String count,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Icon(icon, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            count,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBinCapacitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Bin Capacity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            GestureDetector(
              onTap: () => widget.onNavigateTab?.call(3),
              child: const Text(
                'Manage all',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Stored fill levels (ultrasonic bin sensors pending hardware install)',
          style: TextStyle(
            fontSize: 11,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (_bins.isEmpty)
          AppMessageBanner(
            message: AppMessage.create(
              type: AppMessageType.empty,
              title: 'No Bin Data Found',
              message: 'No bin status entries found in Supabase for this machine.',
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 114,
            ),
            itemCount: _bins.length,
            itemBuilder: (context, index) {
              final bin = _bins[index];
              final label = bin.wasteCategory.isNotEmpty
                  ? '${bin.wasteCategory[0].toUpperCase()}${bin.wasteCategory.substring(1)}'
                  : 'Bin';

              Color badgeBg;
              Color badgeTextColor;
              Color barColor;
              String badgeLabel;

              if (bin.binStatus == 'full') {
                badgeBg = AppColors.errorContainer;
                badgeTextColor = AppColors.onErrorContainer;
                barColor = AppColors.error;
                badgeLabel = 'Full';
              } else if (bin.binStatus == 'almost_full') {
                badgeBg = AppColors.warningContainer;
                badgeTextColor = AppColors.onWarningContainer;
                barColor = AppColors.warning;
                badgeLabel = 'Warning';
              } else {
                badgeBg = AppColors.primaryContainer;
                badgeTextColor = AppColors.onPrimaryContainer;
                barColor = AppColors.secondary;
                badgeLabel = 'Normal';
              }

              return _buildBinCapacityMiniCard(
                category: label,
                percentage: bin.fillPercentage,
                statusBadgeText: badgeLabel,
                statusBadgeColor: badgeBg,
                statusTextColor: badgeTextColor,
                barColor: barColor,
              );
            },
          ),
      ],
    );
  }

  Widget _buildBinCapacityMiniCard({
    required String category,
    required int percentage,
    required String statusBadgeText,
    required Color statusBadgeColor,
    required Color statusTextColor,
    required Color barColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusBadgeColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusBadgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),
          Text(
            '$percentage%',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: statusTextColor == AppColors.onPrimaryContainer
                  ? AppColors.onSurface
                  : statusTextColor,
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percentage / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AiAssistantScreen()),
                );
              },
              child: const Row(
                children: [
                  Icon(Icons.smart_toy_outlined, size: 16, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text(
                    'Ask AI Assistant',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                icon: Icons.monitor_heart_outlined,
                label: 'Live Monitoring',
                onTap: () => widget.onNavigateTab?.call(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionButton(
                icon: Icons.history,
                label: 'Waste History',
                onTap: () => widget.onNavigateTab?.call(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                icon: Icons.delete_outline,
                label: 'Bin Management',
                onTap: () => widget.onNavigateTab?.call(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionButton(
                icon: Icons.analytics_outlined,
                label: 'Analytics',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AnalyticsScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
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

  Widget _buildRecentActivity() {
    final machineCode = _machine?.machineCode ?? MockData.machineCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              _sortingLogs.isEmpty
                  ? '0 events'
                  : 'Latest ${_sortingLogs.length} events',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_sortingLogs.isEmpty)
          AppMessageBanner(
            message: AppMessage.create(
              type: AppMessageType.empty,
              title: 'No Sorting Activity',
              message: 'No sorting logs recorded in Supabase yet.',
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Column(
              children: List.generate(_sortingLogs.length, (index) {
                final log = _sortingLogs[index];
                final isSuccess = log.sortingResult.toLowerCase() == 'success';
                final catName = log.detectedCategory.isNotEmpty
                    ? '${log.detectedCategory[0].toUpperCase()}${log.detectedCategory.substring(1)}'
                    : 'Waste';
                final title = log.itemDescription ?? '$catName Sorted';
                final formattedTime =
                    DateFormat('hh:mm a').format(log.recordedAt.toLocal());

                return _buildActivityItem(
                  title: title,
                  subtitle: '$formattedTime · $machineCode',
                  icon: isSuccess
                      ? _getCategoryIcon(log.detectedCategory)
                      : Icons.error_outline,
                  iconColor: isSuccess
                      ? AppColors.getCategoryColor(log.detectedCategory)
                      : AppColors.error,
                  badgeText: isSuccess ? 'Success' : 'Failed',
                  isSuccess: isSuccess,
                  showDivider: index < _sortingLogs.length - 1,
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildActivityItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String badgeText,
    required bool isSuccess,
    required bool showDivider,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSuccess
                            ? AppColors.surfaceContainerLow
                            : AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isSuccess
                      ? AppColors.primaryContainer
                      : AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSuccess
                        ? AppColors.onPrimaryContainer
                        : AppColors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.outlineVariant,
          ),
      ],
    );
  }
}
