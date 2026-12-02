import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthSession extends ChangeNotifier {
  AuthSession._() {
    _subscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      state,
    ) {
      final user = state.session?.user;
      isLoggedIn = user != null;
      currentUid = user?.id;
      emailVerified = user?.emailConfirmedAt != null;
      _isReady = true;
      notifyListeners();
    });
  }

  static final AuthSession instance = AuthSession._();

  late final StreamSubscription<AuthState> _subscription;

  bool isLoggedIn = false;
  String? currentUid;
  bool emailVerified = false;
  bool _isReady = false;
  bool get isReady => _isReady;

  Future<bool> refreshEmailVerified() async {
    if (Supabase.instance.client.auth.currentUser == null) return false;
    final response = await Supabase.instance.client.auth.getUser();
    emailVerified = response.user?.emailConfirmedAt != null;
    notifyListeners();
    return emailVerified;
  }

  Future<void> logout() => Supabase.instance.client.auth.signOut();

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
