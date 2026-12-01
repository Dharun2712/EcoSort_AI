import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/mock/mock_data.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/notification_model.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Service for in-app notifications with Supabase persistence and RLS scoping.
class NotificationService {
  NotificationService._();

  static List<NotificationModel>? _notifications;
  static DateTime? _lastSyncedAt;

  static List<NotificationModel> get _current {
    _notifications ??= List<NotificationModel>.from(MockData.notifications);
    return _notifications!;
  }

  // ---------------------------------------------------------------------------
  // Fetch all notifications
  // ---------------------------------------------------------------------------

  /// Returns every [NotificationModel] for the current user, ordered most-recent first.
  static Future<List<NotificationModel>> fetchAll() async {
    final res = await fetchAllWithStatus();
    return res.data;
  }

  static Future<CachedDataResult<List<NotificationModel>>> fetchAllWithStatus() async {
    if (SupabaseService.isInitialized) {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) {
        return CachedDataResult(
          data: const [],
          fetchedAt: DateTime.now(),
          isStale: false,
          isDemoData: false,
          error: ApiErrorResponse.unauthenticated(),
        );
      }

      try {
        final response = await RetryHelper.execute(
          () => SupabaseService.client
              .from('notifications')
              .select()
              .or('user_id.eq.${user.id},user_id.is.null')
              .order('created_at', ascending: false)
              .limit(40),
          maxAttempts: 2,
        );
        final list = (response as List)
            .map((json) => NotificationModel.fromJson(json as Map<String, dynamic>))
            .toList();
        _notifications = list;
        _lastSyncedAt = DateTime.now();
        return CachedDataResult(
          data: List<NotificationModel>.from(list),
          fetchedAt: _lastSyncedAt!,
          isStale: false,
          isDemoData: false,
        );
      } catch (_) {
        return CachedDataResult(
          data: _notifications != null ? List<NotificationModel>.from(_notifications!) : const [],
          fetchedAt: _lastSyncedAt ?? DateTime.now(),
          isStale: true,
          isDemoData: false,
          error: ApiErrorResponse.serviceUnavailable(
            message: 'Unable to fetch notifications from Supabase.',
          ),
        );
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 50));
    final list = List<NotificationModel>.from(_current)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return CachedDataResult(
      data: list,
      fetchedAt: DateTime.now(),
      isStale: false,
      isDemoData: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Mark as read
  // ---------------------------------------------------------------------------

  /// Marks a single notification as read.
  static Future<NotificationModel?> markAsRead(String notificationId) async {
    if (SupabaseService.isInitialized) {
      if (SupabaseService.client.auth.currentUser == null) return null;
      try {
        final response = await SupabaseService.client
            .from('notifications')
            .update({'is_read': true})
            .eq('id', notificationId)
            .select()
            .single();
        final updated = NotificationModel.fromJson(response);
        if (_notifications != null) {
          final index = _notifications!.indexWhere((n) => n.id == notificationId);
          if (index != -1) _notifications![index] = updated;
        }
        return updated;
      } catch (_) {
        return null;
      }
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

  /// Marks every notification for the current user as read.
  static Future<int> markAllAsRead() async {
    if (SupabaseService.isInitialized) {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return 0;
      try {
        await SupabaseService.client
            .from('notifications')
            .update({'is_read': true})
            .or('user_id.eq.${user.id},user_id.is.null')
            .eq('is_read', false);
      } catch (_) {}
      if (_notifications != null) {
        for (int i = 0; i < _notifications!.length; i++) {
          _notifications![i] = _notifications![i].copyWith(isRead: true);
        }
      }
      return _notifications?.length ?? 0;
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
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return 0;
      try {
        final response = await SupabaseService.client
            .from('notifications')
            .select('id')
            .or('user_id.eq.${user.id},user_id.is.null')
            .eq('is_read', false);
        return (response as List).length;
      } catch (_) {
        return _notifications?.where((n) => !n.isRead).length ?? 0;
      }
    }

    return _current.where((n) => !n.isRead).length;
  }

  /// Resets the in-memory notification data back to the original mock values.
  static void reset() {
    _notifications = null;
    _lastSyncedAt = null;
  }
}
