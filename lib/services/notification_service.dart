import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/notification_model.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for in-app notifications with Supabase persistence.
class NotificationService {
  NotificationService._();

  static List<NotificationModel>? _notifications;

  static List<NotificationModel> get _current {
    _notifications ??= List<NotificationModel>.from(MockData.notifications);
    return _notifications!;
  }

  // ---------------------------------------------------------------------------
  // Fetch all notifications
  // ---------------------------------------------------------------------------

  /// Returns every [NotificationModel], ordered most-recent first.
  static Future<List<NotificationModel>> fetchAll() async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('notifications')
            .select()
            .order('created_at', ascending: false)
            .limit(40);
        final list = (response as List)
            .map((json) => NotificationModel.fromJson(json as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) {
          _notifications = list;
          return list;
        }
      } catch (_) {}
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    return List<NotificationModel>.unmodifiable(
      _current..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  // ---------------------------------------------------------------------------
  // Mark as read
  // ---------------------------------------------------------------------------

  /// Marks a single notification as read.
  static Future<NotificationModel?> markAsRead(String notificationId) async {
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('notifications')
            .update({'is_read': true})
            .eq('id', notificationId)
            .select()
            .single();
        final updated = NotificationModel.fromJson(response);
        final index = _current.indexWhere((n) => n.id == notificationId);
        if (index != -1) _current[index] = updated;
        return updated;
      } catch (_) {}
    }

    final index = _current.indexWhere((n) => n.id == notificationId);
    if (index == -1) return null;

    final updated = _current[index].copyWith(isRead: true);
    _current[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Mark all as read
  // ---------------------------------------------------------------------------

  /// Marks every notification as read.
  static Future<int> markAllAsRead() async {
    if (SupabaseService.isInitialized) {
      try {
        await SupabaseService.client
            .from('notifications')
            .update({'is_read': true})
            .eq('is_read', false);
      } catch (_) {}
    }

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
    if (SupabaseService.isInitialized) {
      try {
        final response = await SupabaseService.client
            .from('notifications')
            .select()
            .eq('is_read', false);
        return (response as List).length;
      } catch (_) {}
    }

    return _current.where((n) => !n.isRead).length;
  }

  /// Resets the in-memory notification data back to the original mock values.
  static void reset() {
    _notifications = null;
  }
}
