class AppConstants {
  AppConstants._();

  /// Application name displayed throughout the UI.
  static const String appName = 'EcoSort AI';

  /// Default machine code used when no machine is configured.
  static const String defaultMachineCode = 'ECO-001';

  /// Supported waste categories for classification.
  static const List<String> wasteCategories = [
    'metal',
    'plastic',
    'paper',
    'organic',
  ];

  /// Display-friendly labels for waste categories.
  static const Map<String, String> wasteCategoryLabels = {
    'metal': 'Metal',
    'plastic': 'Plastic',
    'paper': 'Paper',
    'organic': 'Organic',
  };

  /// Supabase project URL.
  static const String supabaseUrl = 'https://jrijmndjwkcgghyqpevj.supabase.co';

  /// Supabase publishable API key.
  static const String supabaseAnonKey =
      'sb_publishable_04AZ4JYZAcMPNNbAllXJRA_SFJQAqrX';
}
