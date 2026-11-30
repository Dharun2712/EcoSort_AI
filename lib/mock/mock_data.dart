import 'package:ecosort_ai/models/bin_status.dart';
import 'package:ecosort_ai/models/machine.dart';
import 'package:ecosort_ai/models/notification_model.dart';
import 'package:ecosort_ai/models/sorting_log.dart';
import 'package:ecosort_ai/models/waste_record.dart';

class MockData {
  MockData._();

  // ── Machine Info ──
  static const String machineCode = 'ECO-001';
  static const String machineName = 'Machine ECO-001';
  static const String machineLocation = 'College Campus · Block A';
  static const String machineController = 'ESP32-S3 · Wi-Fi';
  static const String machineStatus = 'online';
  static const String lastUpdated = '2 mins ago';

  static final Machine machine = Machine(
    id: 'eco-001',
    machineCode: machineCode,
    machineName: machineName,
    connectionStatus: machineStatus,
    location: machineLocation,
    lastSeen: DateTime.now().subtract(const Duration(minutes: 2)),
    createdAt: DateTime(2026, 1, 1),
  );

  // ── Collection Overview ──
  static const int totalWasteCollected = 1428;
  static const int todayItems = 112;
  static const int todayBins = 4;

  static const int plasticCount = 482;
  static const int metalCount = 264;
  static const int paperCount = 391;
  static const int organicCount = 291;

  // ── Bin Statuses ──
  static final List<BinStatus> binStatuses = [
    BinStatus(
      id: 'bin-1',
      machineId: 'eco-001',
      wasteCategory: 'metal',
      fillPercentage: 42,
      binStatus: 'normal',
      lastEmptiedAt: DateTime.now().subtract(const Duration(hours: 26)),
      updatedAt: DateTime.now(),
    ),
    BinStatus(
      id: 'bin-2',
      machineId: 'eco-001',
      wasteCategory: 'plastic',
      fillPercentage: 82,
      binStatus: 'almost_full',
      lastEmptiedAt: DateTime.now().subtract(const Duration(hours: 12)),
      updatedAt: DateTime.now(),
    ),
    BinStatus(
      id: 'bin-3',
      machineId: 'eco-001',
      wasteCategory: 'paper',
      fillPercentage: 58,
      binStatus: 'normal',
      lastEmptiedAt: DateTime.now().subtract(const Duration(hours: 28)),
      updatedAt: DateTime.now(),
    ),
    BinStatus(
      id: 'bin-4',
      machineId: 'eco-001',
      wasteCategory: 'organic',
      fillPercentage: 94,
      binStatus: 'full',
      lastEmptiedAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now(),
    ),
  ];

  static List<BinStatus> get bins => binStatuses;

  // ── Recent Activity (Sorting Logs) ──
  static final List<SortingLog> recentActivity = [
    SortingLog(
      id: 'sl-1',
      machineId: 'eco-001',
      detectedCategory: 'plastic',
      sortingResult: 'success',
      itemDescription: 'Plastic Sorted',
      recordedAt: DateTime.now().copyWith(hour: 10, minute: 42),
    ),
    SortingLog(
      id: 'sl-2',
      machineId: 'eco-001',
      detectedCategory: 'metal',
      sortingResult: 'success',
      itemDescription: 'Metal Sorted',
      recordedAt: DateTime.now().copyWith(hour: 10, minute: 39),
    ),
    SortingLog(
      id: 'sl-3',
      machineId: 'eco-001',
      detectedCategory: 'organic',
      sortingResult: 'failed',
      itemDescription: 'Organic Jam Retry',
      recordedAt: DateTime.now().copyWith(hour: 10, minute: 31),
    ),
  ];

  // ── Live Monitoring ──
  static const String currentDetectionType = 'Plastic';
  static const String currentDetectionItem = 'PET Water Bottle';
  static const String currentDetectionTime = '10:42:15 AM';
  static const String lastUpdateTime = '10:42:18 AM';
  static const String sortingStatus = 'Sorted to Bin #2';

  // ── Waste Records ──
  static final List<WasteRecord> wasteRecords = [
    WasteRecord(
      id: 'wr-1',
      machineId: 'eco-001',
      wasteCategory: 'plastic',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      classificationStatus: 'success',
      itemDescription: 'PET Water Bottle',
    ),
    WasteRecord(
      id: 'wr-2',
      machineId: 'eco-001',
      wasteCategory: 'metal',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(minutes: 8)),
      classificationStatus: 'success',
      itemDescription: 'Aluminium Soda Can',
    ),
    WasteRecord(
      id: 'wr-3',
      machineId: 'eco-001',
      wasteCategory: 'organic',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(minutes: 16)),
      classificationStatus: 'failed',
      itemDescription: 'Banana Peel (Jam Retry)',
    ),
    WasteRecord(
      id: 'wr-4',
      machineId: 'eco-001',
      wasteCategory: 'paper',
      quantity: 2,
      detectedAt: DateTime.now().subtract(const Duration(minutes: 25)),
      classificationStatus: 'success',
      itemDescription: 'Printed Office Paper',
    ),
    WasteRecord(
      id: 'wr-5',
      machineId: 'eco-001',
      wasteCategory: 'plastic',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(minutes: 42)),
      classificationStatus: 'success',
      itemDescription: 'Polypropylene Food Container',
    ),
    WasteRecord(
      id: 'wr-6',
      machineId: 'eco-001',
      wasteCategory: 'metal',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 10)),
      classificationStatus: 'success',
      itemDescription: 'Steel Bottle Cap',
    ),
    WasteRecord(
      id: 'wr-7',
      machineId: 'eco-001',
      wasteCategory: 'organic',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 35)),
      classificationStatus: 'success',
      itemDescription: 'Food Scrap / Fruit Core',
    ),
    WasteRecord(
      id: 'wr-8',
      machineId: 'eco-001',
      wasteCategory: 'paper',
      quantity: 1,
      detectedAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 12)),
      classificationStatus: 'success',
      itemDescription: 'Cardboard Box Flap',
    ),
  ];

  // ── Waste Category Stats ──
  static const Map<String, Map<String, int>> wasteCategoryStats = {
    'metal': {'daily': 18, 'weekly': 112, 'monthly': 264, 'total': 264},
    'plastic': {'daily': 41, 'weekly': 219, 'monthly': 482, 'total': 482},
    'paper': {'daily': 29, 'weekly': 168, 'monthly': 391, 'total': 391},
    'organic': {'daily': 24, 'weekly': 134, 'monthly': 291, 'total': 291},
  };

  // ── Waste Distribution (Percentages) ──
  static const Map<String, double> wasteDistribution = {
    'plastic': 33.8,
    'paper': 27.4,
    'organic': 20.3,
    'metal': 18.5,
  };

  // ── Daily Collection (Items per day) ──
  static const List<Map<String, dynamic>> dailyCollection = [
    {'day': 'Mon', 'count': 82, 'percentage': 0.55},
    {'day': 'Tue', 'count': 108, 'percentage': 0.72},
    {'day': 'Wed', 'count': 96, 'percentage': 0.64},
    {'day': 'Thu', 'count': 138, 'percentage': 0.92, 'isHighlight': true},
    {'day': 'Fri', 'count': 120, 'percentage': 0.80},
    {'day': 'Sat', 'count': 66, 'percentage': 0.44},
    {'day': 'Sun', 'count': 57, 'percentage': 0.38},
  ];

  // ── Weekly Trends (4-week volume) ──
  static const List<int> weeklyTrends = [490, 560, 610, 633];

  // ── Notifications ──
  static final List<NotificationModel> notifications = [
    NotificationModel(
      id: 'notif-1',
      userId: 'user-001',
      title: 'Organic Bin Full (94%)',
      message: 'Organic bin capacity reached threshold. Please empty.',
      notificationType: 'bin_alert',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
    ),
    NotificationModel(
      id: 'notif-2',
      userId: 'user-001',
      title: 'Plastic Bin Almost Full (82%)',
      message: 'Plastic bin has reached 82% capacity on ECO-001.',
      notificationType: 'bin_alert',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 20)),
    ),
    NotificationModel(
      id: 'notif-3',
      userId: 'user-001',
      title: 'Organic Jam Detected & Retried',
      message: 'Conveyor servo detected temporary diverter stall; auto-cleared.',
      notificationType: 'sorting_activity',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 45)),
    ),
    NotificationModel(
      id: 'notif-4',
      userId: 'user-001',
      title: 'ECO-001 Firmware Synchronized',
      message: 'Sensor calibrations and telemetry synced with Supabase edge.',
      notificationType: 'system',
      isRead: true,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];
}
