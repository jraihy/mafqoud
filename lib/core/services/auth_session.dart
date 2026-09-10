import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Bridges the existing `isLoggedIn`-based routing in `main.dart` (and
/// the logout button in Settings/Profile) to REAL Firebase auth state.
///
/// Previously this was a plain in-memory bool flipped by hand — a demo
/// stand-in with no real backend behind it. Now [isLoggedIn] mirrors
/// `FirebaseAuth.instance.authStateChanges()`, so: a successful sign-in
/// anywhere in the app is reflected here automatically, a token
/// expiring or the account being disabled server-side is reflected
/// here automatically, and calling [logout] actually signs the user
/// out of Firebase (not just flips a local flag).
class AuthSession extends ChangeNotifier {
  AuthSession._() {
    _subscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      isLoggedIn = user != null;
      currentUid = user?.uid;
      emailVerified = user?.emailVerified ?? false;
      _isReady = true;
      notifyListeners();
    });
  }

  static final AuthSession instance = AuthSession._();

  late final StreamSubscription<User?> _subscription;

  bool isLoggedIn = false;
  String? currentUid;
  bool emailVerified = false;

  /// Called after the user taps "I've verified" on the pending screen —
  /// `authStateChanges` doesn't re-fire just because `emailVerified`
  /// flipped server-side, so this forces a fresh check and updates
  /// local state directly.
  Future<bool> refreshEmailVerified() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    await user.reload();
    emailVerified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
    notifyListeners();
    return emailVerified;
  }

  /// True once the first Firebase auth-state event has arrived, so the
  /// UI can show a splash/loading state instead of briefly flashing the
  /// login screen before Firebase reports an already-signed-in user.
  bool _isReady = false;
  bool get isReady => _isReady;

  Future<void> logout() => FirebaseAuth.instance.signOut();

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
