import 'package:ecosort_ai/core/utils/validation_utils.dart';
import 'package:ecosort_ai/models/api_error_response.dart';
import 'package:ecosort_ai/models/sensor_log.dart';

/// Result of validating an incoming ESP32 sensor payload.
class SensorValidationResult {
  final bool isValid;
  final List<SensorLog> validLogs;
  final List<SensorLog> faultLogs;
  final String? classification;
  final ApiErrorResponse? error;

  const SensorValidationResult({
    required this.isValid,
    required this.validLogs,
    required this.faultLogs,
    this.classification,
    this.error,
  });
}

/// Validates ESP32 sensor readings and refuses to classify waste if any
/// required sensor emits out-of-range, malformed, or fault values.
class SensorValidationService {
  SensorValidationService._();

  static final List<SensorLog> _recordedFaults = [];

  static List<SensorLog> get recordedFaults =>
      List<SensorLog>.unmodifiable(_recordedFaults);

  static void clearFaults() => _recordedFaults.clear();

  /// Validates raw sensor telemetry map from ESP32:
  /// `{ 'machine_id': '...', 'inductive': 0|1, 'moisture': 0..4095, 'rgb': [r,g,b] }`.
  static SensorValidationResult validateAndClassify(Map<String, dynamic> payload) {
    final machineId = payload['machine_id'] as String? ?? 'eco-001';
    final now = DateTime.now();
    final validLogs = <SensorLog>[];
    final faultLogs = <SensorLog>[];

    // 1. Validate inductive sensor
    final inductiveRaw = payload['inductive'];
    if (inductiveRaw is num &&
        ValidationUtils.isValidSensorReading('inductive', inductiveRaw)) {
      validLogs.add(SensorLog(
        id: 'ind-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'inductive',
        sensorValue: inductiveRaw.toString(),
        sensorStatus: 'active',
        recordedAt: now,
      ));
    } else {
      final fault = SensorLog(
        id: 'ind-fault-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'inductive',
        sensorValue: inductiveRaw?.toString() ?? 'missing',
        sensorStatus: 'error',
        recordedAt: now,
      );
      faultLogs.add(fault);
      _recordedFaults.add(fault);
    }

    // 2. Validate moisture sensor
    final moistureRaw = payload['moisture'];
    if (moistureRaw is num &&
        ValidationUtils.isValidSensorReading('moisture', moistureRaw)) {
      validLogs.add(SensorLog(
        id: 'moist-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'moisture',
        sensorValue: moistureRaw.toString(),
        sensorStatus: 'active',
        recordedAt: now,
      ));
    } else {
      final fault = SensorLog(
        id: 'moist-fault-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'moisture',
        sensorValue: moistureRaw?.toString() ?? 'missing',
        sensorStatus: 'error',
        recordedAt: now,
      );
      faultLogs.add(fault);
      _recordedFaults.add(fault);
    }

    // 3. Validate RGB colour sensor
    final rgbRaw = payload['rgb'];
    final bool rgbValid = rgbRaw is List &&
        rgbRaw.length == 3 &&
        rgbRaw.every((c) => c is num && ValidationUtils.isValidSensorReading('color', c));
    if (rgbValid) {
      validLogs.add(SensorLog(
        id: 'rgb-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'color',
        sensorValue: rgbRaw.join(','),
        sensorStatus: 'active',
        recordedAt: now,
      ));
    } else {
      final fault = SensorLog(
        id: 'rgb-fault-${now.microsecondsSinceEpoch}',
        machineId: machineId,
        sensorType: 'color',
        sensorValue: rgbRaw?.toString() ?? 'missing',
        sensorStatus: 'error',
        recordedAt: now,
      );
      faultLogs.add(fault);
      _recordedFaults.add(fault);
    }

    // Never classify waste if any sensor reading is invalid!
    if (faultLogs.isNotEmpty) {
      return SensorValidationResult(
        isValid: false,
        validLogs: validLogs,
        faultLogs: faultLogs,
        classification: null,
        error: ApiErrorResponse.invalidData(
          message:
              'Invalid sensor reading detected on ${faultLogs.map((f) => f.sensorType).join(', ')}. Classification aborted.',
        ),
      );
    }

    // Validated classification using hardware thresholds
    final isMetal = (inductiveRaw as num) == 0;
    String category;
    if (isMetal) {
      category = 'metal';
    } else if ((moistureRaw as num) > 2400) {
      category = 'organic';
    } else {
      final r = (rgbRaw[0] as num);
      final b = (rgbRaw[2] as num);
      category = b > r ? 'plastic' : 'paper';
    }

    return SensorValidationResult(
      isValid: true,
      validLogs: validLogs,
      faultLogs: const [],
      classification: category,
    );
  }
}
