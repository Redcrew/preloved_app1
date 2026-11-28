import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'api.dart';
import 'push_service.dart';

/// Everything about signing in goes through Firebase Authentication.
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get user => _auth.currentUser;

  /// Creates the account and emails a verification link.
  static Future<void> register(String email, String password) async {
    final cred =
        await _auth.createUserWithEmailAndPassword(email: email, password: password);
    try {
      await cred.user?.sendEmailVerification();
    } catch (_) {
      // The account exists; the user can tap "Resend email" on the next screen.
    }
  }

  static Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  static Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
    } else {
      await _auth.signInWithProvider(provider);
    }
  }

  static Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  static Future<void> resendVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Re-checks with Firebase whether the email link was opened.
  static Future<bool> refreshVerified() async {
    final u = _auth.currentUser;
    if (u == null) return false;
    await u.reload();
    // A fresh token is needed so the backend sees the verified email.
    await _auth.currentUser?.getIdToken(true);
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<void> signOut() async {
    await PushService.removeToken(); // this phone stops getting this account's messages
    Api.currentUser = null;
    await _auth.signOut();
  }

  /// True when the person just closed the Google window (not an error).
  static bool isCancelled(Object e) =>
      e is FirebaseAuthException &&
      (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled' ||
          e.code == 'canceled');

  static String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'That email address does not look right.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account with this email already exists. Try signing in instead.';
        case 'weak-password':
          return 'Choose a stronger password (at least 8 characters).';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a few minutes and try again.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'account-exists-with-different-credential':
          return 'This email is already registered with another sign-in method.';
        case 'operation-not-allowed':
          return 'This sign-in method is not turned on in Firebase yet.';
        default:
          return 'Sign-in failed (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
