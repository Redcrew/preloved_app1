import 'dart:async';

import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class VerifyEmailScreen extends StatefulWidget {
  final Future<void> Function() onVerified;
  const VerifyEmailScreen({super.key, required this.onVerified});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  int _cooldown = 0;
  Timer? _timer;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(String m, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = m;
      _isError = error;
    });
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final ok = await AuthService.refreshVerified();
      if (ok) {
        await widget.onVerified();
        return;
      }
      _say('Not verified yet. Open the link in your email first, then tap this again.',
          error: true);
    } catch (e) {
      _say(AuthService.friendlyError(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    if (_cooldown > 0) return;
    try {
      await AuthService.resendVerification();
      _say('Verification email sent. Check your inbox and spam folder.');
      setState(() => _cooldown = 30);
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => _cooldown--);
        if (_cooldown <= 0) t.cancel();
      });
    } catch (e) {
      _say(AuthService.friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.user?.email ?? 'your email';
    const red = Color(0xFFE5484D);
    const green = Color(0xFF2FA46A);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 44),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: cardDecoration(context, radius: 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration:
                              BoxDecoration(color: context.tint, shape: BoxShape.circle),
                          child: Icon(Icons.mark_email_unread_outlined,
                              size: 36, color: context.brand),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Verify your email',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                        'We sent a link to $email. Open it, then come back here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.muted, height: 1.4),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tone(context, _isError ? red : green),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(_message!,
                              style: TextStyle(color: _isError ? red : context.ink)),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _busy ? null : _check,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5))
                              : const Text("I've verified my email",
                                  style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _cooldown > 0 ? null : _resend,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                            _cooldown > 0 ? 'Resend email ($_cooldown)' : 'Resend email'),
                      ),
                      TextButton(
                        onPressed: AuthService.signOut,
                        child: const Text('Use a different account'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
