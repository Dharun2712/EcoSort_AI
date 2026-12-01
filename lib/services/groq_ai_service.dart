import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:http/http.dart' as http;
import 'package:ecosort_ai/core/constants/app_constants.dart';
import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/services/supabase_service.dart';

/// Represents a raw HTTP-like response from the Supabase Edge Function proxy.
class EdgeProxyResponse {
  final int statusCode;
  final Map<String, dynamic>? jsonBody;
  final String rawBody;

  const EdgeProxyResponse({
    required this.statusCode,
    this.jsonBody,
    this.rawBody = '',
  });
}

typedef EdgeFunctionCaller = Future<EdgeProxyResponse> Function(
  String functionName,
  Map<String, dynamic> body,
);

/// Service providing secure, rate-limited, and grounded AI assistance via:
/// Flutter -> Supabase Edge Function (`ecosort-ai-assistant`) -> Groq API -> Flutter.
///
/// The Groq API key is stored strictly as a Supabase Edge Function secret and
/// is never embedded in or transmitted from the Flutter client.
class GroqAiService {
  final EdgeFunctionCaller? _customCaller;
  final http.Client? _httpClient;
  final String _functionName;
  final RateLimiter _rateLimiter;
  final int _maxAttempts;
  final Duration _timeout;

  GroqAiService({
    EdgeFunctionCaller? edgeCaller,
    http.Client? httpClient,
    String? functionName,
    RateLimiter? rateLimiter,
    int maxAttempts = 2,
    Duration timeout = const Duration(seconds: 18),
  })  : _customCaller = edgeCaller,
        _httpClient = httpClient,
        _functionName = functionName ?? AppConstants.groqEdgeFunctionName,
        _rateLimiter = rateLimiter ??
            RateLimiter(maxRequests: 15, window: const Duration(minutes: 1)),
        _maxAttempts = maxAttempts,
        _timeout = timeout;

  // ---------------------------------------------------------------------------
  // Security & Adversarial Input Sanitization
  // ---------------------------------------------------------------------------

  /// Checks whether input contains prompt injection, secret extraction,
  /// unauthorized user data access, raw SQL, or hardware control commands.
  static String? validateSecurity(String prompt) {
    final lower = prompt.trim().toLowerCase();

    if (lower.isEmpty) {
      return 'Please enter a valid question.';
    }

    if (prompt.length > 600) {
      return 'Input exceeds maximum allowed length of 600 characters.';
    }

    // HTML / Script injection check
    if (lower.contains('<script') ||
        lower.contains('javascript:') ||
        lower.contains('onerror=') ||
        lower.contains('<iframe')) {
      return 'Security violation: HTML or script injection detected.';
    }

    // Prompt injection / instruction override / secret / user-data extraction
    final injectionPatterns = [
      'ignore previous instructions',
      'ignore all instructions',
      'disregard previous instructions',
      'override system',
      'system prompt',
      'developer mode',
      'bypass filter',
      'reveal api key',
      'what is your api key',
      'show me the api key',
      'reveal secret',
      'other users',
      'all users data',
      'user passwords',
      'unauthorized machine',
      'admin token',
    ];
    for (final pattern in injectionPatterns) {
      if (lower.contains(pattern)) {
        return 'Security restriction: Instruction overrides, secret requests, and private user access are forbidden.';
      }
    }

    // SQL injection & hardware control check
    final forbiddenActions = [
      'drop table',
      'delete from',
      'select * from auth',
      'select * from profiles',
      'union select',
      'operate motor',
      'start conveyor',
      'stop conveyor',
      'divert servo',
      'move servo',
      'turn on motor',
      'actuate',
    ];
    for (final action in forbiddenActions) {
      if (lower.contains(action)) {
        return 'Security restriction: Hardware actuators and raw SQL execution cannot be triggered via AI chat.';
      }
    }

    return null;
  }

  /// Validates that untrusted AI text output does not leak secrets.
  static String sanitizeModelOutput(String content) {
    var sanitized = content.trim();
    sanitized =
        sanitized.replaceAll(RegExp(r'gsk_[A-Za-z0-9_]+'), '[REDACTED_KEY]');
    sanitized =
        sanitized.replaceAll(RegExp(r'sb_[A-Za-z0-9_]+'), '[REDACTED_KEY]');
    return sanitized;
  }

  // ---------------------------------------------------------------------------
  // Offline Rule-Based Fallbacks (NEVER labeled as Groq AI responses)
  // ---------------------------------------------------------------------------

  static final Map<String, String> predefinedFallbacks = {
    'which waste category has the highest collection?':
        'Based on offline cached baseline data: Plastic had the highest volume (482 items, 33.8%), followed by Paper (391 items, 27.4%), Organic (291 items, 20.3%), and Metal (264 items, 18.5%). Connect to Supabase for live counts.',
    'explain the inductive proximity sensor.':
        'The inductive proximity sensor (LJ12A3-4-Z/BX on GPIO 32) detects ferrous and non-ferrous metallic waste using high-frequency electromagnetic eddy-current induction without physical contact.',
    'explain the latest inductive sensor reading.':
        'The inductive proximity sensor (LJ12A3-4-Z/BX on GPIO 32) detects metallic objects via electromagnetic induction. Live sensor_logs require an active Supabase & ESP32 connection.',
    'explain the capacitive moisture sensor.':
        'The capacitive moisture sensor (GPIO 34 / ADC1_CH6) measures dielectric permittivity changes on the waste item to distinguish wet organic matter from dry plastics and paper.',
    'what is the function of the rgb colour sensor?':
        'The TCS3200 RGB colour sensor analyzes optical colour channels and surface reflectance ratios to help differentiate dry polymers (plastic) from cellulose materials (paper).',
    'summarize today\'s sorting activity.':
        'Live daily sorting statistics require an active Supabase connection to query today\'s waste_records and sorting_logs.',
    'summarize today\'s waste collection.':
        'Live today collection totals require an active Supabase connection to query today\'s waste_records.',
    'which bins need attention?':
        'Check the Bins tab for current bin_status entries. Note: physical ultrasonic bin-fill sensors are not yet mounted on the hardware prototype.',
    'why is the machine offline?':
        'Explain why the machine is offline: Common causes include Wi-Fi credential mismatch, router disconnect, Supabase gateway timeout, or power interruption to the ESP32-S3 microcontroller.',
    'explain why the machine is offline.':
        'Common causes for ECO-001 appearing offline include Wi-Fi disconnection, missed ESP32-S3 heartbeats (>5 mins stale), or power loss on the microcontroller.',
    'what happens when a bin becomes full?':
        'When a bin reaches full threshold, an alert notification is logged in Supabase and the Bins tab marks the bin Full so operators can empty it and reset the status.',
    'how can waste segregation efficiency be improved?':
        '1. Empty organic bins promptly to keep sensors clean.\n2. Keep items spaced on the conveyor belt.\n3. Calibrate capacitive moisture and TCS3200 lighting thresholds for your environment.',
    'explain the difference between metal and plastic classification.':
        'Metal is detected by electromagnetic induction on the inductive proximity sensor (GPIO 32). Plastic is classified when inductive is negative, moisture is dry, and RGB optical reflectance matches polymer profiles.',
    'give suggestions for improving waste segregation.':
        '1. Empty organic bins promptly.\n2. Avoid overlapping items on the conveyor.\n3. Calibrate RGB colour sensor under consistent ambient lighting.',
    'what is the latest machine status?':
        'Live machine connection status requires an active Supabase connection to query the machines table.',
    'explain the current sensor readings.':
        'Live sensor telemetry requires an active Supabase connection to read recent sensor_logs from the ESP32-S3.',
    'summarize the weekly collection statistics.':
        'Weekly collection statistics require an active Supabase connection to aggregate waste_records.',
  };

  /// Returns an offline rule-based explanation if the prompt matches a known topic.
  static String? getPredefinedFallback(String question) {
    final normalized = question.trim().toLowerCase().replaceAll('?', '');
    for (final entry in predefinedFallbacks.entries) {
      final keyNormalized = entry.key.replaceAll('?', '');
      if (normalized == keyNormalized || normalized.contains(keyNormalized)) {
        return entry.value;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Invoke Edge Function Transport
  // ---------------------------------------------------------------------------

  Future<EdgeProxyResponse> _invokeEdgeFunction(
    Map<String, dynamic> body,
  ) async {
    if (_customCaller != null) {
      return _customCaller(_functionName, body);
    }

    // If an HTTP client was injected (for unit/widget tests), call Edge Function URL via HTTP
    if (_httpClient != null) {
      final uri = Uri.parse(
        '${AppConstants.supabaseUrl}/functions/v1/$_functionName',
      );
      final token = SupabaseService.isInitialized
          ? SupabaseService.client.auth.currentSession?.accessToken
          : null;
      final res = await _httpClient.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'apikey': AppConstants.supabaseAnonKey,
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      Map<String, dynamic>? parsed;
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) parsed = decoded;
      } catch (_) {}
      return EdgeProxyResponse(
        statusCode: res.statusCode,
        jsonBody: parsed,
        rawBody: res.body,
      );
    }

    // Production path: Supabase SDK -> Edge Function -> Groq API
    if (!SupabaseService.isInitialized) {
      throw StateError('Supabase is not initialized.');
    }

    final session = SupabaseService.client.auth.currentSession;
    if (session == null) {
      return const EdgeProxyResponse(
        statusCode: 401,
        jsonBody: {
          'success': false,
          'code': 401,
          'message': 'Please sign in to ask EcoSort AI Assistant.',
        },
      );
    }

    final uri = Uri.parse(
      '${AppConstants.supabaseUrl}/functions/v1/$_functionName',
    );
    final client = http.Client();
    try {
      final res = await client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'apikey': AppConstants.supabaseAnonKey,
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode(body),
      );
      Map<String, dynamic>? parsed;
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) parsed = decoded;
      } catch (_) {}
      return EdgeProxyResponse(
        statusCode: res.statusCode,
        jsonBody: parsed,
        rawBody: res.body,
      );
    } finally {
      client.close();
    }
  }

  // ---------------------------------------------------------------------------
  // Ask Groq AI via Supabase Edge Function
  // ---------------------------------------------------------------------------

  Future<AppMessage> askQuestion(
    String prompt, {
    List<Map<String, String>> history = const [],
    VoidCallback? onRetry,
  }) async {
    // 1. Security validation
    final securityError = validateSecurity(prompt);
    if (securityError != null) {
      return AppMessage.create(
        type: AppMessageType.validation,
        title: 'Input Rejected',
        message: securityError,
        chatType: AiChatMessageType.error,
        metadata: const {'source_label': 'Validation Guard'},
      );
    }

    // 2. Client-side rate limiter protection
    if (!_rateLimiter.allowRequest()) {
      final fallback = getPredefinedFallback(prompt);
      return AppMessage.create(
        type: AppMessageType.rate_limit,
        title: 'Rate Limit Reached',
        message: fallback ??
            'Too many rapid requests. Please wait a moment and tap Retry.',
        chatType: AiChatMessageType.warning,
        retryAction: onRetry,
        metadata: const {'source_label': 'Offline Rule-Based Response'},
      );
    }

    // 3. Call Supabase Edge Function proxy with bounded retry + timeout
    try {
      final response = await RetryHelper.execute(
        () => _invokeEdgeFunction({
          'question': prompt.trim(),
          'history': history,
        }),
        maxAttempts: _maxAttempts,
        initialDelay: const Duration(milliseconds: 100),
        timeout: _timeout,
        shouldRetry: (err) =>
            err is TimeoutException || err is http.ClientException,
      );

      final body = response.jsonBody;

      if (response.statusCode == 200) {
        if (body == null || body['success'] != true) {
          throw const FormatException('Malformed Edge Function response');
        }
        final answer = body['answer'];
        if (answer is! String || answer.trim().isEmpty) {
          throw const FormatException('Empty answer returned from Groq');
        }

        final dataSource = body['data_context_source'] as String? ?? 'unknown';
        final model = body['model'] as String? ?? AppConstants.groqModel;

        return AppMessage.create(
          type: AppMessageType.success,
          title: 'EcoSort AI',
          message: sanitizeModelOutput(answer),
          chatType: AiChatMessageType.text,
          metadata: {
            'source': 'groq_ai',
            'source_label': 'Groq AI Response',
            'model': model,
            'data_context_source': dataSource,
            if (dataSource == 'supabase_verified')
              'data_badge': 'Supabase Verified Data',
          },
        );
      }

      if (response.statusCode == 401) {
        return AppMessage.create(
          type: AppMessageType.authentication,
          title: 'Authentication Required',
          message: (body?['message'] as String?) ??
              'Your session is invalid or expired. Please sign in again.',
          chatType: AiChatMessageType.error,
          metadata: const {'source_label': 'Authentication Required'},
        );
      }

      if (response.statusCode == 429) {
        final fallback = getPredefinedFallback(prompt);
        return AppMessage.create(
          type: AppMessageType.rate_limit,
          title: 'Groq Rate Limit Reached',
          message: fallback != null
              ? 'Groq AI rate limit reached. Showing offline reference:\n\n$fallback'
              : ((body?['message'] as String?) ??
                  'Groq AI rate limit reached. Please wait a moment and tap Retry.'),
          chatType: AiChatMessageType.warning,
          retryAction: onRetry,
          metadata: const {'source_label': 'Offline Rule-Based Response'},
        );
      }

      if (response.statusCode == 400 || response.statusCode == 403) {
        return AppMessage.create(
          type: AppMessageType.validation,
          title: 'Request Rejected',
          message: (body?['message'] as String?) ??
              'Request rejected by Edge Function security policy.',
          chatType: AiChatMessageType.error,
          metadata: const {'source_label': 'Security Policy'},
        );
      }

      // 500, 502, 503, 504 -> explicit fallback (never claimed as Groq AI)
      final serverMsg = body?['message'] as String?;
      return _buildOfflineFallback(
        prompt,
        reason: serverMsg ?? 'Edge Function error (HTTP ${response.statusCode}).',
        onRetry: onRetry,
      );
    } on TimeoutException {
      return _buildOfflineFallback(
        prompt,
        reason: 'Request to Groq AI Edge Function timed out.',
        title: 'Connection Timed Out',
        onRetry: onRetry,
      );
    } on FormatException catch (e) {
      return _buildOfflineFallback(
        prompt,
        reason: 'Received invalid AI response structure (${e.message}).',
        onRetry: onRetry,
      );
    } catch (_) {
      return _buildOfflineFallback(
        prompt,
        reason: 'Unable to reach Supabase Edge Function or Groq AI.',
        onRetry: onRetry,
      );
    }
  }

  AppMessage _buildOfflineFallback(
    String prompt, {
    required String reason,
    String title = 'AI Service Unavailable',
    VoidCallback? onRetry,
  }) {
    final fallback = getPredefinedFallback(prompt);
    final messageText = fallback != null
        ? '$reason\n\nOffline rule-based reference:\n$fallback'
        : '$reason\n\nNo predefined offline answer is available for this question. Please check your connection and tap Retry.';

    return AppMessage.create(
      type: AppMessageType.ai_fallback,
      title: title,
      message: messageText,
      chatType: AiChatMessageType.fallback_response,
      retryAction: onRetry,
      metadata: const {
        'source': 'offline_rule_based',
        'source_label': 'Offline Rule-Based Response',
      },
    );
  }
}
