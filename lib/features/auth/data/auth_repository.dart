import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/services/supabase_config.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/features/auth/domain/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

class AuthRepository {
  AuthRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final clientId = kIsWeb
        ? SupabaseConfig.googleWebClientId
        : SupabaseConfig.googleClientId;
    await _googleSignIn.initialize(
      clientId: isAndroid || clientId.isEmpty ? null : clientId,
      serverClientId: kIsWeb || SupabaseConfig.googleWebClientId.isEmpty
          ? null
          : SupabaseConfig.googleWebClientId,
    );
    _googleInitialized = true;
  }

  Stream<AuthUser?> get authStateChanges => _client.auth.onAuthStateChange.map(
    (state) => _toAuthUser(state.session?.user),
  );

  User? get currentUser => _client.auth.currentUser;

  bool get hasActiveSession => _client.auth.currentSession != null;

  bool get emailVerified => _client.auth.currentUser?.emailConfirmedAt != null;

  AuthUser? _toAuthUser(User? user) {
    if (user == null) return null;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      emailVerified: user.emailConfirmedAt != null,
      fullName:
          (metadata['full_name'] as String?) ??
          (metadata['name'] as String?) ??
          '',
      photoUrl:
          (metadata['avatar_url'] as String?) ??
          (metadata['picture'] as String?),
    );
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthFailure('unknown');
      return await _fetchOrCreateProfile(user);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<AppUser> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        emailRedirectTo: SupabaseConfig.authRedirectUrl,
        data: {'full_name': fullName.trim(), 'phone': phone.trim()},
      );
      final user = response.user;
      if (user == null) throw const AuthFailure('unknown');
      return AppUser(
        uid: user.id,
        fullName: fullName.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final started = await _client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: SupabaseConfig.authRedirectUrl,
        );
        if (!started) throw const AuthFailure('oauth-start-failed');
        return;
      }

      await _ensureGoogleInitialized();
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure('unknown');
      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      final user = response.user;
      if (user == null) throw const AuthFailure('unknown');
      await _fetchOrCreateProfile(user);
    } on GoogleSignInException catch (error) {
      throw _mapGoogleSignInError(error);
    } on AuthException catch (error) {
      throw _mapGoogleAuthError(error);
    }
  }

  Future<void> linkGoogleAccount() async {
    try {
      await _ensureGoogleInitialized();
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure('unknown');
      await _client.auth.linkIdentityWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (error) {
      throw _mapGoogleSignInError(error);
    } on AuthException catch (error) {
      throw _mapGoogleAuthError(error);
    }
  }

  Future<void> unlinkGoogleAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthFailure('unknown');
    final identities = user.identities ?? const <UserIdentity>[];
    UserIdentity? googleIdentity;
    for (final identity in identities) {
      if (identity.provider == 'google') {
        googleIdentity = identity;
        break;
      }
    }
    if (googleIdentity == null) throw const AuthFailure('provider-not-linked');
    if (identities.length <= 1) throw const AuthFailure('last-sign-in-method');
    try {
      await _client.auth.unlinkIdentity(googleIdentity);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  bool get hasGoogleLinked =>
      _client.auth.currentUser?.identities?.any(
        (identity) => identity.provider == 'google',
      ) ??
      false;

  bool get hasPasswordLinked =>
      _client.auth.currentUser?.identities?.any(
        (identity) => identity.provider == 'email',
      ) ??
      false;

  Future<void> resendVerificationEmail({String? email}) async {
    final targetEmail = email ?? _client.auth.currentUser?.email;
    if (targetEmail == null || targetEmail.isEmpty) return;
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: targetEmail,
        emailRedirectTo: SupabaseConfig.authRedirectUrl,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<bool> refreshEmailVerifiedStatus() async {
    if (_client.auth.currentUser == null) return false;
    try {
      final response = await _client.auth.getUser();
      return response.user?.emailConfirmedAt != null;
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: SupabaseConfig.authRedirectUrl,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<AppUser?> fetchProfile(String uid) async {
    if (_client.auth.currentUser?.id != uid) return null;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (row == null) return _fetchOrCreateProfile(_client.auth.currentUser!);
    return AppUser.fromRow(row);
  }

  Future<void> updateProfile(AppUser user) async {
    if (_client.auth.currentUser?.id != user.uid) {
      throw StateError('Cannot update another user’s profile.');
    }
    await _client
        .from('profiles')
        .update({
          'full_name': user.fullName,
          'email': user.email,
          'phone': user.phone,
          'profession': user.profession,
          'address': user.address,
          'education': user.education,
          'photo_url': user.photoUrl,
          'nearby_alerts_enabled': user.nearbyAlertsEnabled,
          'notify_radius_km': user.notifyRadiusKm,
          'home_latitude': user.homeGeoPoint?.latitude,
          'home_longitude': user.homeGeoPoint?.longitude,
        })
        .eq('id', user.uid);
  }

  Future<void> updateAuthProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final metadata = <String, dynamic>{...?user.userMetadata};
    if (displayName != null) metadata['full_name'] = displayName;
    if (photoUrl != null) metadata['avatar_url'] = photoUrl;
    try {
      await _client.auth.updateUser(UserAttributes(data: metadata));
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> updateNearbyAlertPrefs(
    String uid, {
    required bool enabled,
    required int radiusKm,
    GeoPoint? homeGeoPoint,
  }) async {
    if (_client.auth.currentUser?.id != uid) {
      throw StateError('Cannot change another user’s alert preferences.');
    }
    final values = <String, dynamic>{
      'nearby_alerts_enabled': enabled,
      'notify_radius_km': radiusKm,
      if (homeGeoPoint != null) ...{
        'home_latitude': homeGeoPoint.latitude,
        'home_longitude': homeGeoPoint.longitude,
      },
    };
    await _client.from('profiles').update(values).eq('id', uid);
  }

  Future<AppUser> _fetchOrCreateProfile(User user) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row != null) return AppUser.fromRow(row);

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final fullName =
        (metadata['full_name'] as String?)?.trim() ??
        (metadata['name'] as String?)?.trim() ??
        '';
    final photoUrl =
        metadata['avatar_url'] as String? ?? metadata['picture'] as String?;
    final profile = AppUser(
      uid: user.id,
      fullName: fullName,
      email: user.email ?? '',
      photoUrl: photoUrl,
    );
    await _client.from('profiles').insert({
      'id': profile.uid,
      'full_name': profile.fullName,
      'email': profile.email,
      'photo_url': profile.photoUrl,
      'nearby_alerts_enabled': profile.nearbyAlertsEnabled,
      'notify_radius_km': profile.notifyRadiusKm,
    });
    final created = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();
    return AppUser.fromRow(created);
  }

  Future<void> updateEmail(String newEmail) async {
    if (_client.auth.currentUser == null) throw const AuthFailure('unknown');
    try {
      await _client.auth.updateUser(
        UserAttributes(email: newEmail.trim().toLowerCase()),
        emailRedirectTo: SupabaseConfig.authRedirectUrl,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || user.email == null) throw const AuthFailure('unknown');
    try {
      await _client.auth.signInWithPassword(
        email: user.email!,
        password: currentPassword,
      );
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> completePasswordRecovery(String newPassword) async {
    if (_client.auth.currentUser == null) throw const AuthFailure('unknown');
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<void> deleteAccount({String? password}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthFailure('unknown');
    try {
      if (password != null && password.isNotEmpty && user.email != null) {
        await _client.auth.signInWithPassword(
          email: user.email!,
          password: password,
        );
      }
      final response = await _client.functions.invoke('delete-account');
      if (response.status < 200 || response.status >= 300) {
        throw const AuthFailure('unknown');
      }
      try {
        await _client.auth.signOut(scope: SignOutScope.local);
      } catch (e) {
        debugPrint('Local signOut after deleteAccount failed: $e');
      }
    } on FunctionException catch (error) {
      debugPrint('delete-account function failed: status=${error.status}');
      if (error.status == 401 || error.status == 403) {
        throw const AuthFailure('requires-recent-login');
      }
      throw const AuthFailure('unknown');
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  AuthFailure _mapAuthError(AuthException error) {
    final code = error.code ?? '';
    debugPrint('Supabase auth failed: code=$code, status=${error.statusCode}');
    switch (code) {
      case 'invalid_credentials':
      case 'invalid_grant':
        return const AuthFailure('invalid-credential');
      case 'email_exists':
        return const AuthFailure('email-already-in-use');
      case 'weak_password':
        return const AuthFailure('weak-password');
      case 'email_not_confirmed':
        return const AuthFailure('email-not-verified');
      case 'user_banned':
        return const AuthFailure('user-disabled');
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return const AuthFailure('too-many-requests');
      case 'provider_already_linked':
        return const AuthFailure('provider-already-linked');
      case 'identity_already_exists':
        return const AuthFailure('credential-already-in-use');
      default:
        if (error.statusCode == '0') {
          return const AuthFailure('network-request-failed');
        }
        return const AuthFailure('unknown');
    }
  }

  AuthFailure _mapGoogleAuthError(AuthException error) {
    final code = error.code ?? '';
    final mappedError = _mapAuthError(error);
    if (code == 'provider_disabled') {
      return const AuthFailure('google-provider-disabled');
    }
    if (code == 'invalid_credentials' ||
        code == 'invalid_grant' ||
        error.statusCode == '400') {
      return const AuthFailure('google-token-invalid');
    }
    return mappedError;
  }

  AuthFailure _mapGoogleSignInError(GoogleSignInException error) {
    debugPrint('Google sign-in failed: ${error.code}');
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return const AuthFailure('cancelled');
    }
    if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
      return const AuthFailure('google-configuration');
    }
    return const AuthFailure('unknown');
  }
}
