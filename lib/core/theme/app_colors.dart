import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF176B45);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDDF5E7);
  static const Color onPrimaryContainer = Color(0xFF002111);

  // Secondary
  static const Color secondary = Color(0xFF2E9D68);
  static const Color onSecondary = Color(0xFF002111);
  static const Color secondaryContainer = Color(0xFFC0FFD6);
  static const Color onSecondaryContainer = Color(0xFF002111);

  // Surface
  static const Color background = Color(0xFFF7F9F7);
  static const Color onBackground = Color(0xFF182820);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF182820);
  static const Color surfaceContainerLow = Color(0xFFF4F8F5);
  static const Color surfaceContainer = Color(0xFFEBF2ED);
  static const Color surfaceContainerHigh = Color(0xFFE1EBE4);
  static const Color onSurfaceVariant = Color(0xFF55615A);
  static const Color secondaryText = Color(0xFF758179);

  // Outline
  static const Color outline = Color(0xFFBDCAC0);
  static const Color outlineVariant = Color(0xFFD9E6DC);

  // Warning
  static const Color warning = Color(0xFFF2A93B);
  static const Color onWarning = Color(0xFF182820);
  static const Color warningContainer = Color(0xFFFEF3DC);
  static const Color onWarningContainer = Color(0xFF3D2600);

  // Error
  static const Color error = Color(0xFFDC5252);
  static const Color onError = Color(0xFF181818);
  static const Color errorContainer = Color(0xFFFDECEC);
  static const Color onErrorContainer = Color(0xFF410002);

  // Waste category colors
  static const Color categoryMetal = Color(0xFF475569);
  static const Color categoryPlastic = Color(0xFF0284C7);
  static const Color categoryPaper = Color(0xFFD97706);
  static const Color categoryOrganic = Color(0xFF2E9D68);

  /// Returns the color associated with a waste category.
  static Color getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'metal':
        return categoryMetal;
      case 'plastic':
        return categoryPlastic;
      case 'paper':
        return categoryPaper;
      case 'organic':
        return categoryOrganic;
      default:
        return primary;
    }
  }
}
