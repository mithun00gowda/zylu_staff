import 'package:flutter/foundation.dart';

/// NFR-2: API base URL.
///
/// Override with `--dart-define=API_BASE_URL=http://192.168.1.10:8000/api`
/// (needed on a physical phone; run the backend with `--host=0.0.0.0`).
class AppConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    // The Android emulator reaches the host machine through 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }
}
