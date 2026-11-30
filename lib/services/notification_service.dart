import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/notification_model.dart';

/// Service for in-app notifications.
///
/// Currently returns mock data but is structured so that every method can be
/// swapped to a real Supabase query without changing the call-sites.
class NotificationService {
  NotificationService._();

  // Internal mutable copy so that read-state changes persist within a session.
  static List<NotificationModel>? _notifications;

  static List<NotificationModel> get _current {
    _notifications ??=
        List<NotificationModel>.from(MockData.notifications);
    return _notifications!;
  }

  // ---------------------------------------------------------------------------
  // Fetch all notifications
  // ---------------------------------------------------------------------------

  /// Returns every [NotificationModel], ordered most-recent first.
  static Future<List<NotificationModel>> fetchAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List<NotificationModel>.unmodifiable(
      _current..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  // ---------------------------------------------------------------------------
  // Mark as read
  // ---------------------------------------------------------------------------

  /// Marks a single notification as read.
  ///
  /// Returns the updated [NotificationModel], or `null` if [notificationId]
  /// was not found.
  static Future<NotificationModel?> markAsRead(String notificationId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final index = _current.indexWhere((n) => n.id == notificationId);
    if (index == -1) return null;

    final updated = _current[index].copyWith(isRead: true);
    _current[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Mark all as read
  // ---------------------------------------------------------------------------

  /// Marks every notification as read. Returns the total number of
  /// notifications that were updated.
  static Future<int> markAllAsRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    int count = 0;
    for (int i = 0; i < _current.length; i++) {
      if (!_current[i].isRead) {
        _current[i] = _current[i].copyWith(isRead: true);
        count++;
      }
    }
    return count;
  }

  // ---------------------------------------------------------------------------
  // Unread count
  // ---------------------------------------------------------------------------

  /// Returns the number of unread notifications.
  static Future<int> getUnreadCount() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _current.where((n) => !n.isRead).length;
  }

  // ---------------------------------------------------------------------------
  // Reset (useful for testing / demo resets)
  // ---------------------------------------------------------------------------

  /// Resets the in-memory notification data back to the original mock values.
  static void reset() {
    _notifications = null;
  }
}
