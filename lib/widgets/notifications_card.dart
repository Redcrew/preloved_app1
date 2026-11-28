import 'package:flutter/material.dart';

import '../push_service.dart';
import '../theme.dart';

/// Card on the Profile page to turn message notifications on.
class NotificationsCard extends StatefulWidget {
  const NotificationsCard({super.key});

  @override
  State<NotificationsCard> createState() => _NotificationsCardState();
}

class _NotificationsCardState extends State<NotificationsCard> {
  PushStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final s = await PushService.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _enable() async {
    setState(() => _busy = true);
    final s = await PushService.enable();
    if (mounted) {
      setState(() {
        _status = s;
        _busy = false;
      });
    }
  }

  String get _text {
    switch (_status) {
      case PushStatus.enabled:
        return 'On. You will get a notification when someone sends you a message, even when Preloved is closed.';
      case PushStatus.blocked:
        return 'Notifications are blocked. Turn them on for this app in your phone or browser settings, then come back.';
      case PushStatus.unsupported:
        return 'This browser does not support notifications. Try Chrome on Android, or the Preloved app.';
      case PushStatus.failed:
        return 'Could not turn on notifications. Check your internet connection and try again.';
      case PushStatus.canAsk:
        return 'Get a notification when someone sends you a message, even when Preloved is closed.';
      case null:
        return 'Checking…';
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _status == PushStatus.enabled;
    final showButton =
        _status == PushStatus.canAsk || _status == PushStatus.failed;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(enabled ? Icons.notifications_active : Icons.notifications_none_rounded,
                  color: context.brand),
              const SizedBox(width: 10),
              const Text('Message notifications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Text(_text, style: TextStyle(color: context.muted, height: 1.4)),
          if (showButton) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _enable,
              icon: _busy
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.notifications_active_outlined),
              label: const Text('Turn on notifications'),
            ),
          ],
        ],
      ),
    );
  }
}
