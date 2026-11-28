import 'package:flutter/foundation.dart';

/// Set when building the online version:
///   flutter build web --release --dart-define=API_URL=https://your-backend.onrender.com
const String _apiUrlFromBuild = String.fromEnvironment('API_URL');

/// Where the Preloved backend (preloved-api) is running.
///
/// - Online build: the address given with API_URL
/// - Chrome / web on the same computer: localhost
/// - Android emulator: 10.0.2.2 (the emulator's name for your computer)
String get apiBaseUrl {
  if (_apiUrlFromBuild.isNotEmpty) {
    return _apiUrlFromBuild.endsWith('/')
        ? _apiUrlFromBuild.substring(0, _apiUrlFromBuild.length - 1)
        : _apiUrlFromBuild;
  }
  if (kIsWeb) return 'http://localhost:5000';
  return 'http://10.0.2.2:5000';
}

/// Public key for web notifications (not a secret).
/// Firebase console > Project settings > Cloud Messaging > Web Push certificates >
/// "Generate key pair", then paste the key between the quotes below.
const String kVapidKey = String.fromEnvironment(
  'VAPID_KEY',
  defaultValue: 'BOI6NEYmsfMIsrAh5zJMddTpUuRMetn0PqC4bDca9j4CsE8DQB1151n7bzL4urd73F2GW-tuAFxlVIZ4hMpRLhc',
);
