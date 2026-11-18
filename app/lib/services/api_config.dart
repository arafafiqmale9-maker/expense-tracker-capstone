import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _configuredUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_configuredUrl.isNotEmpty) {
      return _configuredUrl;
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000';
    }

    // Android emulator default.
    // For a physical phone, use --dart-define=API_BASE_URL=...
    return 'http://127.0.0.1:8000';
  }
}
