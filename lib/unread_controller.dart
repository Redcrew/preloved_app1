import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';

/// Keeps the number shown on the Messages tab badge up to date.
class UnreadController {
  static final ValueNotifier<int> count = ValueNotifier(0);
  static Timer? _timer;

  static Future<void> refresh() async {
    try {
      count.value = await Api.getUnreadCount();
    } catch (_) {}
  }

  static void start() {
    refresh();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
    count.value = 0;
  }
}
