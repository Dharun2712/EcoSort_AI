import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort_ai/core/utils/resilience_helper.dart';
import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/services/sensor_validation_service.dart';

void main() {
  group('ValidationUtils - Authentication Validation', () {
    test('valid email passes validation', () {
      expect(ValidationUtils.validateEmail('admin@ecosort.ai'), isNull);
      expect(ValidationUtils.validateEmail('user.name+tag@college.edu'), isNull);
    });

    test('invalid and empty email fail validation', () {
      expect(ValidationUtils.validateEmail('invalid-email'), isNotNull);
      expect(ValidationUtils.validateEmail('user@'), isNotNull);
      expect(ValidationUtils.validateEmail(''), isNotNull);
      expect(ValidationUtils.validateEmail(null), isNotNull);
    });

    test('password and mismatch validation behave correctly', () {
      expect(ValidationUtils.validatePassword(''), isNotNull);
      expect(ValidationUtils.validatePassword('12345'), isNotNull);
      expect(ValidationUtils.validatePassword('password123'), isNull);
      expect(ValidationUtils.validatePasswordConfirm('password123', 'different'), isNotNull);
      expect(ValidationUtils.validatePasswordConfirm('password123', 'password123'), isNull);
    });
  });

  group('SensorValidationService & Fault Recording', () {
    setUp(() {
      SensorValidationService.clearFaults();
    });

    test('validates physical sensor bounds and classifies valid payloads', () {
      // Metal detection (inductive == 0)
      final metalResult = SensorValidationService.validateAndClassify({
        'machine_id': 'eco-001',
        'inductive': 0,
        'moisture': 500,
        'rgb': [120, 120, 120],
      });
      expect(metalResult.isValid, isTrue);
      expect(metalResult.classification, equals('metal'));
      expect(metalResult.faultLogs, isEmpty);

      // Organic detection (inductive == 1, moisture > 2400)
      final organicResult = SensorValidationService.validateAndClassify({
        'machine_id': 'eco-001',
        'inductive': 1,
        'moisture': 2900,
        'rgb': [90, 80, 40],
      });
      expect(organicResult.isValid, isTrue);
      expect(organicResult.classification, equals('organic'));

      // Plastic detection (dry, blue > red)
      final plasticResult = SensorValidationService.validateAndClassify({
        'machine_id': 'eco-001',
        'inductive': 1,
        'moisture': 820,
        'rgb': [42, 110, 198],
      });
      expect(plasticResult.isValid, isTrue);
      expect(plasticResult.classification, equals('plastic'));
    });

    test('refuses classification and records fault on invalid or missing sensor reading', () {
      final invalid = SensorValidationService.validateAndClassify({
        'machine_id': 'eco-001',
        'inductive': 99, // Invalid binary inductive value
        'moisture': -50, // Out of 12-bit ADC range
        'rgb': [42, 300], // Invalid length and range
      });

      expect(invalid.isValid, isFalse);
      expect(invalid.classification, isNull);
      expect(invalid.error?.code, equals(422));
      expect(invalid.faultLogs.length, equals(3));
      expect(SensorValidationService.recordedFaults.length, equals(3));
    });
  });

  group('ApiErrorResponse & AppMessage Standards', () {
    test('supports all standard HTTP error codes without exposing secrets', () {
      final responses = [
        ApiErrorResponse.validationError(),
        ApiErrorResponse.unauthenticated(),
        ApiErrorResponse.forbidden(),
        ApiErrorResponse.notFound(),
        ApiErrorResponse.conflict(),
        ApiErrorResponse.invalidData(),
        ApiErrorResponse.rateLimit(),
        ApiErrorResponse.internalError(),
        ApiErrorResponse.upstreamFailure(),
        ApiErrorResponse.serviceUnavailable(),
        ApiErrorResponse.gatewayTimeout(),
      ];

      expect(
        responses.map((r) => r.code).toList(),
        equals([400, 401, 403, 404, 409, 422, 429, 500, 502, 503, 504]),
      );

      for (final res in responses) {
        final json = res.toJson();
        expect(json['success'], isFalse);
        expect(json['request_id'], startsWith('req-'));
        expect(json['message'], isNotEmpty);
      }
    });

    test('AppMessage supports all 12 message types with accessible labels and icons', () {
      for (final type in AppMessageType.values) {
        final msg = AppMessage.create(
          type: type,
          title: 'Title for ${type.name}',
          message: 'Body for ${type.name}',
        );
        expect(msg.accessibilityLabel, isNotEmpty);
        expect(msg.icon, isNotNull);
        expect(msg.color, isNotNull);
        expect(msg.containerColor, isNotNull);
      }
    });
  });

  group('OfflineWriteQueue Safety & Idempotency', () {
    test('prevents duplicates and blocks dangerous hardware commands', () async {
      final queue = OfflineWriteQueue();

      final op = QueuedWriteOperation(
        idempotencyKey: 'log-123',
        operationType: 'waste_record_insert',
        payload: {'waste_category': 'plastic'},
      );
      expect(queue.enqueue(op), isTrue);
      expect(queue.enqueue(op), isFalse); // Duplicate rejected
      expect(queue.pendingOperations.length, equals(1));

      // Rejects hardware control commands
      expect(
        () => queue.enqueue(
          QueuedWriteOperation(
            idempotencyKey: 'hw-1',
            operationType: 'start_conveyor',
            payload: {},
          ),
        ),
        throwsArgumentError,
      );

      final flushed = await queue.flush((_) async {});
      expect(flushed, equals(1));
      expect(queue.pendingOperations, isEmpty);
    });
  });
}
