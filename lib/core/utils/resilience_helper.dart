import 'dart:async';
import 'dart:math';

import 'package:ecosort_ai/models/api_error_response.dart';

/// Wraps fetched data with cache, staleness, and demo-mode metadata so the UI
/// never confuses cached or demonstration data with live hardware telemetry.
class CachedDataResult<T> {
  final T data;
  final DateTime fetchedAt;
  final bool isStale;
  final bool isDemoData;
  final ApiErrorResponse? error;

  const CachedDataResult({
    required this.data,
    required this.fetchedAt,
    this.isStale = false,
    this.isDemoData = false,
    this.error,
  });

  bool get isLive => !isStale && !isDemoData && error == null;
}

/// Executes asynchronous operations with bounded retries, exponential backoff,
/// and random jitter to handle transient network/cloud failures safely.
class RetryHelper {
  RetryHelper._();

  static final Random _random = Random();

  static Future<T> execute<T>(
    Future<T> Function() action, {
    int maxAttempts = 3,
    Duration initialDelay = const Duration(milliseconds: 200),
    Duration timeout = const Duration(seconds: 10),
    bool Function(Object error)? shouldRetry,
  }) async {
    assert(maxAttempts >= 1);
    Object? lastError;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await action().timeout(timeout);
      } catch (error) {
        lastError = error;
        final retryAllowed = shouldRetry?.call(error) ?? _defaultShouldRetry(error);
        if (attempt >= maxAttempts || !retryAllowed) {
          rethrow;
        }
        final backoffMs = initialDelay.inMilliseconds * (1 << (attempt - 1));
        final jitterMs = _random.nextInt(max(1, backoffMs ~/ 2));
        await Future<void>.delayed(Duration(milliseconds: backoffMs + jitterMs));
      }
    }

    throw lastError ?? StateError('RetryHelper failed without captured error.');
  }

  static bool _defaultShouldRetry(Object error) {
    if (error is TimeoutException) return true;
    if (error is ApiErrorResponse) return error.retryable;
    final msg = error.toString().toLowerCase();
    return msg.contains('socket') ||
        msg.contains('timeout') ||
        msg.contains('connection') ||
        msg.contains('502') ||
        msg.contains('503') ||
        msg.contains('504');
  }
}

/// Sliding-window rate limiter to protect Groq AI and cloud endpoints from bursts.
class RateLimiter {
  final int maxRequests;
  final Duration window;
  final List<DateTime> _timestamps = [];

  RateLimiter({
    this.maxRequests = 10,
    this.window = const Duration(minutes: 1),
  });

  bool allowRequest({DateTime? now}) {
    final current = now ?? DateTime.now();
    _timestamps.removeWhere((t) => current.difference(t) >= window);
    if (_timestamps.length >= maxRequests) {
      return false;
    }
    _timestamps.add(current);
    return true;
  }

  void reset() => _timestamps.clear();
}

/// Safe offline queue for idempotent data writes.
///
/// Explicitly rejects dangerous hardware-control operations (motors, servos,
/// conveyor overrides) so stale queued commands never actuate physical machinery
/// unexpectedly upon reconnection.
class OfflineWriteQueue {
  static const Set<String> _forbiddenHardwareOps = {
    'motor_control',
    'servo_actuate',
    'conveyor_override',
    'hardware_command',
    'start_conveyor',
    'stop_conveyor',
  };

  final List<QueuedWriteOperation> _pending = [];
  final Set<String> _seenIdempotencyKeys = {};

  List<QueuedWriteOperation> get pendingOperations =>
      List<QueuedWriteOperation>.unmodifiable(_pending);

  /// Enqueues a safe operation. Returns `false` if duplicate or unsafe.
  bool enqueue(QueuedWriteOperation op) {
    if (_forbiddenHardwareOps.contains(op.operationType.toLowerCase())) {
      throw ArgumentError(
        'Safety restriction: Hardware control operation "${op.operationType}" cannot be queued offline.',
      );
    }
    if (_seenIdempotencyKeys.contains(op.idempotencyKey)) {
      return false; // Duplicate prevented
    }
    _seenIdempotencyKeys.add(op.idempotencyKey);
    _pending.add(op);
    return true;
  }

  /// Flushes all pending safe operations using [executor]. Stops on first failure.
  Future<int> flush(Future<void> Function(QueuedWriteOperation op) executor) async {
    var flushed = 0;
    while (_pending.isNotEmpty) {
      final next = _pending.first;
      await executor(next);
      _pending.removeAt(0);
      flushed++;
    }
    return flushed;
  }

  void clear() {
    _pending.clear();
    _seenIdempotencyKeys.clear();
  }
}

class QueuedWriteOperation {
  final String idempotencyKey;
  final String operationType;
  final Map<String, dynamic> payload;
  final DateTime queuedAt;

  QueuedWriteOperation({
    required this.idempotencyKey,
    required this.operationType,
    required this.payload,
    DateTime? queuedAt,
  }) : queuedAt = queuedAt ?? DateTime.now();
}
