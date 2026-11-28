import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';
import 'config.dart';

enum PushStatus { enabled, canAsk, blocked, unsupported, failed }

/// Push notifications (Firebase Cloud Messaging) for the website and the Android app.
class PushService {
  static String? _token;
  static bool _listeningForRefresh = false;

  static String get _platform => kIsWeb ? 'web' : 'android';

  /// Where notifications stand right now.
  static Future<PushStatus> status() async {
    try {
      if (!await FirebaseMessaging.instance.isSupported()) return PushStatus.unsupported;
      final s = await FirebaseMessaging.instance.getNotificationSettings();
      switch (s.authorizationStatus) {
        case AuthorizationStatus.authorized:
        case AuthorizationStatus.provisional:
          return PushStatus.enabled;
        case AuthorizationStatus.denied:
          return PushStatus.blocked;
        default:
          return PushStatus.canAsk;
      }
    } catch (_) {
      return PushStatus.unsupported;
    }
  }

  /// Gets this device's token and tells our backend about it.
  static Future<bool> _register() async {
    final messaging = FirebaseMessaging.instance;
    String? token;
    if (kIsWeb) {
      if (kVapidKey.isEmpty || kVapidKey.startsWith('PASTE')) return false;
      token = await messaging.getToken(vapidKey: kVapidKey);
    } else {
      token = await messaging.getToken();
    }
    if (token == null || token.isEmpty) return false;

    _token = token;
    await Api.registerDevice(token, _platform);

    if (!_listeningForRefresh) {
      _listeningForRefresh = true;
      messaging.onTokenRefresh.listen((t) {
        _token = t;
        Api.registerDevice(t, _platform).catchError((_) {});
      });
    }
    return true;
  }

  /// Asks permission (the phone or browser shows its own question) and turns notifications on.
  static Future<PushStatus> enable() async {
    try {
      final messaging = FirebaseMessaging.instance;
      if (!await messaging.isSupported()) return PushStatus.unsupported;
      final s = await messaging.requestPermission(alert: true, badge: true, sound: true);
      if (s.authorizationStatus == AuthorizationStatus.denied) return PushStatus.blocked;
      return await _register() ? PushStatus.enabled : PushStatus.failed;
    } catch (_) {
      return PushStatus.failed;
    }
  }

  /// If notifications were allowed before, quietly register this device for the signed-in person.
  static Future<void> syncIfGranted() async {
    try {
      if (await status() == PushStatus.enabled) await _register();
    } catch (_) {}
  }

  /// Called when signing out, so this phone stops getting that account's messages.
  static Future<void> removeToken() async {
    final t = _token;
    if (t == null) return;
    try {
      await Api.unregisterDevice(t);
    } catch (_) {}
    _token = null;
  }

  /// Reacts to notifications while the app is open, and to taps on a notification.
  static List<StreamSubscription<RemoteMessage>> attach({
    required VoidCallback onForeground,
    required VoidCallback onOpen,
  }) {
    final subs = <StreamSubscription<RemoteMessage>>[];
    try {
      subs.add(FirebaseMessaging.onMessage.listen((_) => onForeground()));
      subs.add(FirebaseMessaging.onMessageOpenedApp.listen((_) => onOpen()));
      FirebaseMessaging.instance.getInitialMessage().then((m) {
        if (m != null) onOpen();
      }).catchError((_) {});
    } catch (_) {}
    return subs;
  }
}
