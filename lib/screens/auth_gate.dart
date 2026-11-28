import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../auth_service.dart';
import '../widgets/common.dart';
import 'complete_profile_screen.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import 'verify_email_screen.dart';

enum _Step { loading, login, needsVerify, needsProfile, ready, error }

/// Decides which screen to show:
/// not signed in -> login | email not verified -> verify | no profile yet -> profile | else the app
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _sub;
  _Step _step = _Step.loading;
  String? _error;
  String? _uid;
  bool _first = true;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.userChanges().listen((u) {
      final uid = u?.uid;
      // Ignore routine token refreshes of the same person
      if (!_first && uid == _uid) return;
      _first = false;
      _uid = uid;
      _resolve(u);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _refresh() => _resolve(FirebaseAuth.instance.currentUser);

  Future<void> _resolve(User? u) async {
    if (u == null) {
      Api.currentUser = null;
      if (mounted) setState(() => _step = _Step.login);
      return;
    }
    if (mounted) setState(() => _step = _Step.loading);

    if (!u.emailVerified) {
      if (mounted) setState(() => _step = _Step.needsVerify);
      return;
    }
    try {
      await Api.loadProfile();
      if (mounted) setState(() => _step = _Step.ready);
    } on NoProfileException {
      if (mounted) setState(() => _step = _Step.needsProfile);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _step = _Step.error;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong. Please try again.';
          _step = _Step.error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.loading:
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLogo(size: 56),
                SizedBox(height: 28),
                SizedBox(
                    width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)),
              ],
            ),
          ),
        );
      case _Step.login:
        return const LoginScreen();
      case _Step.needsVerify:
        return VerifyEmailScreen(onVerified: _refresh);
      case _Step.needsProfile:
        return CompleteProfileScreen(onDone: _refresh);
      case _Step.ready:
        return const MainShell();
      case _Step.error:
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ErrorState(message: _error ?? 'Could not connect.', onRetry: _refresh),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextButton(
                      onPressed: AuthService.signOut, child: const Text('Sign out')),
                ),
              ],
            ),
          ),
        );
    }
  }
}
