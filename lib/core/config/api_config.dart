import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');

  /// Run with `--dart-define=API_BASE_URL=https://host/api/v1` to point the app
  /// at another server. Otherwise the local backend is used: the Android
  /// emulator reaches the host machine at 10.0.2.2, everything else (web,
  /// desktop, iOS simulator) at localhost.
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }
}
