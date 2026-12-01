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

  /// Formatting guidance sent cleanly via conversation history so the deployed
  /// Edge Function remains untouched while Groq formats answers consistently.
  static const String _formattingPrimerUser =
      'Format your responses in clean Markdown for EcoSort AI students:\n'
      '1. For general questions, organize as appropriate (match length to question) using: '
      '### Answer, ### Explanation, ### Key Points, ### EcoSort Application, ### Example, ### Summary.\n'
      '2. For single waste-item classification (e.g. pencil, apple), use:\n'
      '- **Waste Item:** <name>\n'
      '- **Category:** <Metal | Plastic | Paper | Organic>\n'
      '- **Reason:** <material composition>\n'
      '- **Other Materials:** <mixed parts like graphite, paint, rubber, metal>\n'
      '- **Sorting Recommendation:** <disposal method>\n'
      '- **Important Note:** <mixed-material or unverified-sensor caveat>\n'
      '3. For database collection statistics, render a Markdown table (| Category | Items | Share |), '
      'highlight the highest category, state any ties explicitly, and include the total recorded items using ONLY real context.\n'
      '4. Wrap sensor names/pins in backticks and prefix warnings with > **Warning:** or > **Important Note:**.';

  static const String _formattingPrimerAssistant =
      'Understood. I will format EcoSort AI answers in structured Markdown with clear sections, '
      'classification cards, and tables strictly grounded in verified Supabase data.';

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

    if (lower.contains('<script') ||
        lower.contains('javascript:') ||
        lower.contains('onerror=') ||
        lower.contains('<iframe')) {
      return 'Security violation: HTML or script injection detected.';
    }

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
  // Offline Rule-Based Fallbacks (Markdown formatted, NEVER labeled Groq AI)
  // ---------------------------------------------------------------------------

  static final Map<String, String> predefinedFallbacks = {
    'which waste category has the highest collection?': '''
### Answer
Based on offline cached baseline data, **Plastic** has the highest collection volume with **482 items** (**33.8%**). There are no ties for the highest category in the cached dataset.

### Cached Collection Summary (Demo Data)
| Category | Items | Share |
|---|---:|---:|
| **Plastic (Highest)** | **482** | **33.8%** |
| Paper | 391 | 27.4% |
| Organic | 291 | 20.3% |
| Metal | 264 | 18.5% |
| **Total Recorded** | **1,428** | **100%** |

> **Important Note:** These figures come from offline cached/demo baseline data. Connect to Supabase for live database counts.
''',
    'compare collected waste by category.': '''
### Answer
In the offline cached baseline dataset (**1,428 total items**), **Plastic** leads at **482 items**, with no ties across categories.

| Category | Items | Share | Status |
|---|---:|---:|---|
| **Plastic** | **482** | **33.8%** | Highest |
| Paper | 391 | 27.4% | Second |
| Organic | 291 | 20.3% | Third |
| Metal | 264 | 18.5% | Fourth |
| **Total** | **1,428** | **100%** | Cached Baseline |

> **Important Note:** Connect to Supabase to view live `waste_records` totals.
''',
    'what is the pencil waste category?': '''
### Waste Classification
- **Waste Item:** Pencil
- **Category:** Organic (Wood-cased pencil body, subject to mixed-material check)
- **Reason:** Traditional wooden pencils are primarily composed of cedar or basswood, which is biodegradable plant-derived organic material.
- **Other Materials:** Pencils often contain a **graphite/clay core**, exterior **paint or lacquer**, a **synthetic rubber eraser**, and a **small metal ferrule** (aluminium or brass).
- **Sorting Recommendation:** Separate or trim off the metal ferrule and rubber eraser when possible; place clean wood shavings in **Organic** waste and metallic ferrules in **Metal**.
- **Important Note:** Because a whole pencil combines wood, metal, rubber, and paint, it is a **mixed-material item**. This offline rule-based guide is not a live hardware sensor reading.
''',
    'explain the inductive proximity sensor.': '''
### Answer
The `Inductive Proximity Sensor` (`LJ12A3-4-Z/BX` on `GPIO 32`) detects metallic objects on the EcoSort conveyor belt without touching them.

### Explanation
It projects a high-frequency electromagnetic field from an internal coil. When a ferrous or non-ferrous metal item enters the sensing zone, eddy currents form on the metal surface, altering oscillation amplitude and pulling the digital signal `LOW`.

### Key Points
1. Detects **Metal** waste (aluminium cans, steel caps, tin containers).
2. Ignores non-metallic materials like dry plastic, paper, and organic waste.
3. Connected to `GPIO 32` through voltage-protection circuitry for the `ESP32-S3`.

### EcoSort Application
When `GPIO 32` triggers `LOW`, EcoSort AI immediately routes the item to **Bin #1 (Metal)** before checking moisture or optical colour sensors.
''',
    'explain the latest inductive sensor reading.': '''
### Answer
The `Inductive Proximity Sensor` (`LJ12A3-4-Z/BX` on `GPIO 32`) detects metallic objects via electromagnetic induction.

> **Important Note:** Live `sensor_logs` values require an active Supabase & `ESP32-S3` connection. No live sensor readings are fabricated offline.
''',
    'explain the capacitive moisture sensor.': '''
### Answer
The `Capacitive Moisture Sensor` (`GPIO 34` / `ADC1_CH6`) measures dielectric permittivity changes to distinguish wet **Organic** waste from dry recyclables.

### Explanation
Unlike resistive probes that corrode quickly, capacitive plates measure capacitance changes caused by water content in food scraps or damp organic matter, outputting an analog `12-bit ADC` value (`0–4095`) to the `ESP32-S3`.

### EcoSort Application
After the inductive sensor confirms an item is non-metallic, EcoSort AI checks `ADC1_CH6`. Readings above the configured moisture threshold classify the item as **Organic** and route it to **Bin #4**.
''',
    'what is the function of the rgb colour sensor?': '''
### Answer
The `TCS3200 RGB Colour Sensor` (`GPIO 14, 27, 26, 25, 33`) measures optical colour frequencies and surface reflectance to separate dry **Plastic** from **Paper**.

### Key Points
- Filters light through Red, Green, Blue, and Clear photodiode arrays.
- Outputs pulse frequencies read by the `ESP32-S3` via `pulseIn`.
- Helps differentiate glossy/coloured polymers (**Plastic**) from matte cellulose (**Paper**) once metal and wet organic waste are ruled out.
''',
    'summarize today\'s sorting activity.': '''
### Answer
Live daily sorting counts cannot be retrieved while offline.

> **Important Note:** Connect to Supabase so EcoSort AI can query today's actual `waste_records` and `sorting_logs` entries.
''',
    'summarize today\'s waste collection.': '''
### Answer
Live collection statistics for today require an active Supabase connection to query `waste_records`.

> **Important Note:** Offline mode never invents daily totals. Connect to the internet and tap **Retry Request**.
''',
    'which bins need attention?': '''
### Answer
Check the **Bins** tab for stored `bin_status` entries.

> **Warning:** Physical ultrasonic/laser bin fill-level sensors are not yet mounted on the prototype hardware, so stored fill levels represent demonstration/seed values unless hardware sensors are integrated.
''',
    'why is the machine offline?': '''
### Answer
A machine appears **Offline** when the `ESP32-S3` misses heartbeat updates beyond the configured timeout (`5 minutes`).

### Key Points
1. **Wi-Fi Disconnection:** Router outage or incorrect SSID/password on the `ESP32-S3`.
2. **Power Interruption:** Microcontroller or 5V regulated supply disconnected.
3. **Gateway Timeout:** Transient failure reaching the Supabase ingestion endpoint.
''',
    'explain why the machine is offline.': '''
### Answer
`ECO-001` is marked **Offline** when `last_seen` heartbeats stop arriving from the `ESP32-S3` microcontroller.

### Key Points
- Check `ESP32-S3` Wi-Fi connectivity and power supply.
- Verify Supabase ingestion endpoint availability.
- Cached historical records remain preserved in the app until reconnection.
''',
    'what happens when a bin becomes full?': '''
### Answer
When a bin status reaches **Full**, EcoSort AI logs an alert in `notifications`, highlights the bin card in red on the **Bins** tab, and prompts operators to empty the bin and confirm **Mark as Emptied** (resetting status to `Normal`).

> **Warning:** Do not allow bins to overflow onto the conveyor diverter chutes, as mechanical jams can stall servo arms.
''',
    'how can waste segregation efficiency be improved?': '''
### Answer
Segregation accuracy improves by keeping sensors clean, spacing items individually on the conveyor belt, and calibrating thresholds for local lighting and humidity.

### Key Points
1. **Space Items:** Feed one item at a time so `Inductive`, `Moisture`, and `TCS3200 RGB` sensors read cleanly.
2. **Empty Organic Bin Promptly:** Prevents moisture residue from contaminating dry sensors.
3. **Consistent Lighting:** Shield the `TCS3200` optical zone from harsh ambient glare.
4. **Dry Recyclables:** Rinse and drain bottles so dry plastic is not misclassified as wet organic waste.
''',
    'explain the difference between metal and plastic classification.': '''
### Answer
**Metal** is identified first by the `Inductive Proximity Sensor` (`GPIO 32`) via electromagnetic eddy-current induction, whereas **Plastic** is identified only after metal and wet organic waste are ruled out using the `Capacitive Moisture Sensor` and `TCS3200 RGB` optical sensor.

| Feature | Metal | Plastic |
|---|---|---|
| Primary Sensor | `Inductive Proximity (GPIO 32)` | `Moisture` + `TCS3200 RGB` |
| Physical Principle | Eddy-current magnetic induction | Dry dielectric + optical reflectance |
| Target Bin | **Bin #1 (Metal)** | **Bin #2 (Plastic)** |
''',
    'give suggestions for improving waste segregation.': '''
### Answer
Improve segregation by spacing conveyor items, keeping the organic bin emptied, and stabilizing lighting around the `TCS3200 RGB` sensor.
''',
    'what is the latest machine status?': '''
### Answer
Live machine status requires an active Supabase connection to query the `machines` table.
''',
    'explain the current sensor readings.': '''
### Answer
Live sensor readings require an active Supabase connection to read recent `sensor_logs` from the `ESP32-S3`.
''',
    'summarize the weekly collection statistics.': '''
### Answer
Live weekly collection statistics require an active Supabase connection to aggregate `waste_records`.
''',
  };

  /// Returns an offline rule-based explanation if the prompt matches a known topic.
  static String? getPredefinedFallback(String question) {
    final normalized = question.trim().toLowerCase().replaceAll('?', '');
    for (final entry in predefinedFallbacks.entries) {
      final keyNormalized = entry.key.replaceAll('?', '');
      if (normalized == keyNormalized || normalized.contains(keyNormalized)) {
        return entry.value.trim();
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

    // Production path: Supabase Edge Function -> Groq API -> Flutter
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

    // Inject structured Markdown formatting primer into the production Edge Function
    // history without changing the Edge Function code or breaking mock test contracts.
    final rawHistory =
        (body['history'] as List?)?.cast<Map<String, String>>() ?? [];
    final trimmedHistory =
        rawHistory.length > 4 ? rawHistory.sublist(rawHistory.length - 4) : rawHistory;
    final enrichedBody = {
      'question': body['question'],
      'history': [
        {'role': 'user', 'content': _formattingPrimerUser},
        {'role': 'assistant', 'content': _formattingPrimerAssistant},
        ...trimmedHistory,
      ],
    };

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
        body: jsonEncode(enrichedBody),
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
            'Too many rapid requests. Please wait a moment and tap **Retry Request**.',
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
              ? '> **Warning:** Groq AI rate limit reached. Showing offline rule-based reference below.\n\n$fallback'
              : ((body?['message'] as String?) ??
                  'Groq AI rate limit reached. Please wait a moment and tap **Retry Request**.'),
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
        ? '> **Warning:** $reason\n\n$fallback'
        : '> **Warning:** $reason\n\nNo predefined offline answer is available for this question. Please check your connection and tap **Retry Request**.';

    return AppMessage.create(
      type: AppMessageType.ai_fallback,
      title: title,
      message: messageText,
      chatType: AiChatMessageType.fallback_response,
      retryAction: onRetry,
      metadata: {
        'source': 'offline_rule_based',
        'source_label': 'Offline Rule-Based Response',
        if (fallback != null && fallback.contains('Cached'))
          'data_badge': 'Cached Data',
      },
    );
  }
}
