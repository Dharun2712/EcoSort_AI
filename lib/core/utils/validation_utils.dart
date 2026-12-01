/// Central validation utilities for authentication, sensor readings, and domain models.
class ValidationUtils {
  ValidationUtils._();

  /// Validates email address format.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email cannot be empty.';
    }
    final email = value.trim();
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validates password strength (at least 6 characters).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password cannot be empty.';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  /// Validates matching confirmation password.
  static String? validatePasswordConfirm(String? password, String? confirm) {
    if (confirm == null || confirm.isEmpty) {
      return 'Please confirm your password.';
    }
    if (password != confirm) {
      return 'Passwords do not match.';
    }
    return null;
  }

  /// Validates full name.
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name cannot be empty.';
    }
    if (value.trim().length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    return null;
  }

  /// Validates whether a category is one of the four supported categories.
  static bool isValidWasteCategory(String category) {
    const valid = ['metal', 'plastic', 'paper', 'organic'];
    return valid.contains(category.toLowerCase().trim());
  }

  /// Validates whether a bin fill percentage is within 0-100 range.
  static bool isValidBinPercentage(int? percentage) {
    if (percentage == null) return false;
    return percentage >= 0 && percentage <= 100;
  }

  /// Validates whether a sensor reading is physically possible and within calibration bounds.
  static bool isValidSensorReading(String sensorType, num value) {
    switch (sensorType.toLowerCase().trim()) {
      case 'inductive':
        // LJ12A3 proximity output: binary 0 (detected) or 1 (clear)
        return value == 0 || value == 1;
      case 'moisture':
        // ESP32 12-bit ADC raw range is 0 - 4095
        return value >= 0 && value <= 4095;
      case 'rgb_color':
      case 'color':
        // 8-bit color channel range 0 - 255
        return value >= 0 && value <= 255;
      default:
        return false;
    }
  }

  /// Checks whether a machine heartbeat is considered stale.
  static bool isHeartbeatStale(DateTime? lastSeen, {Duration timeout = const Duration(minutes: 5)}) {
    if (lastSeen == null) return true;
    return DateTime.now().difference(lastSeen) > timeout;
  }
}
