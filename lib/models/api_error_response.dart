/// Standardized API error response format across EcoSort AI services.
///
/// Ensures stack traces, SQL internals, and sensitive keys are never exposed
/// to end users, while providing clear retryability and tracking IDs.
class ApiErrorResponse {
  final bool success;
  final int code;
  final String message;
  final bool retryable;
  final String requestId;
  final Map<String, dynamic>? details;

  const ApiErrorResponse({
    this.success = false,
    required this.code,
    required this.message,
    required this.retryable,
    required this.requestId,
    this.details,
  });

  factory ApiErrorResponse.fromJson(Map<String, dynamic> json) {
    return ApiErrorResponse(
      success: json['success'] as bool? ?? false,
      code: json['code'] as int? ?? 500,
      message: json['message'] as String? ?? 'An unexpected error occurred.',
      retryable: json['retryable'] as bool? ?? false,
      requestId: json['request_id'] as String? ?? 'req-unknown',
      details: json['details'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'code': code,
      'message': message,
      'retryable': retryable,
      'request_id': requestId,
      if (details != null) 'details': details,
    };
  }

  // ---------------------------------------------------------------------------
  // Factory constructors for standard HTTP error statuses
  // ---------------------------------------------------------------------------

  factory ApiErrorResponse.validationError({String? message, String? requestId, Map<String, dynamic>? details}) =>
      ApiErrorResponse(
        code: 400,
        message: message ?? 'Validation error: The provided data is invalid.',
        retryable: false,
        requestId: requestId ?? _generateRequestId(),
        details: details,
      );

  factory ApiErrorResponse.unauthenticated({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 401,
        message: message ?? 'Authentication required. Please sign in again.',
        retryable: false,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.forbidden({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 403,
        message: message ?? 'Access denied. You do not have permission for this resource.',
        retryable: false,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.notFound({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 404,
        message: message ?? 'The requested resource was not found.',
        retryable: false,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.conflict({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 409,
        message: message ?? 'Conflict detected with existing resource state.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.invalidData({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 422,
        message: message ?? 'Unprocessable entity: Sensor readings or payload failed validation.',
        retryable: false,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.rateLimit({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 429,
        message: message ?? 'Too many requests. Please wait before retrying.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.internalError({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 500,
        message: message ?? 'An internal server error occurred. Please try again later.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.upstreamFailure({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 502,
        message: message ?? 'Upstream service failure. Groq or Supabase gateway unreachable.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.serviceUnavailable({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 503,
        message: message ?? 'Service temporarily unavailable. Offline mode active.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  factory ApiErrorResponse.gatewayTimeout({String? message, String? requestId}) =>
      ApiErrorResponse(
        code: 504,
        message: message ?? 'Request timed out waiting for cloud telemetry response.',
        retryable: true,
        requestId: requestId ?? _generateRequestId(),
      );

  static String _generateRequestId() {
    return 'req-${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  String toString() => 'ApiErrorResponse(code: $code, message: $message, retryable: $retryable)';
}
