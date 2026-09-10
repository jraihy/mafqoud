import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';

/// Thin wrapper around Firebase Auth + the `users` Firestore collection.
/// This is the only file in the app allowed to import `firebase_auth`
/// or reference `FirebaseAuth.instance` directly — every other layer
/// talks to [AppUser] and [AuthFailure] instead.
class AuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) throw const AuthFailure('unknown');
      return await _fetchOrBootstrapProfile(uid, fallbackEmail: email);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  Future<AppUser> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) throw const AuthFailure('unknown');
      final uid = firebaseUser.uid;
      await firebaseUser.updateDisplayName(fullName.trim());

      final user = AppUser(
        uid: uid,
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
      );
      await _users.doc(uid).set(user.toFirestore());

      // Firebase's own native verification link — no custom OTP
      // storage, no transactional-email provider to configure. The
      // user can't be blocked from *creating* the account on this
      // (that would need an Identity Platform blocking function, a
      // bigger infrastructure step — see README_PHASE7.md), but the
      // app's routing keeps them on a "please verify" screen instead
      // of Home until `emailVerified` is true.
      await firebaseUser.sendEmailVerification();

      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  /// Sign in (or silently create-and-sign-in, on first use) with
  /// Google. Google has already verified the email address itself, so
  /// there's no separate verification step needed for this path.
  Future<AppUser> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure('unknown');

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) throw const AuthFailure('unknown');

      // Comprehensive multi-source extraction for Google profile data:
      final googleProfile = userCredential.additionalUserInfo?.profile;

      final resolvedName = (account.displayName?.trim().isNotEmpty == true)
          ? account.displayName!.trim()
          : (firebaseUser.displayName?.trim().isNotEmpty == true
              ? firebaseUser.displayName!.trim()
              : ((googleProfile?['name'] as String?)?.trim() ??
                  '${googleProfile?['given_name'] ?? ''} ${googleProfile?['family_name'] ?? ''}'.trim()));

      final resolvedEmail = (account.email.trim().isNotEmpty)
          ? account.email.trim()
          : (firebaseUser.email?.trim().isNotEmpty == true
              ? firebaseUser.email!.trim()
              : ((googleProfile?['email'] as String?)?.trim() ?? ''));

      final resolvedPhoto = (account.photoUrl?.trim().isNotEmpty == true)
          ? account.photoUrl!.trim()
          : (firebaseUser.photoURL?.trim().isNotEmpty == true
              ? firebaseUser.photoURL!.trim()
              : (googleProfile?['picture'] as String?)?.trim());

      // If firebaseUser lacks displayName or photoURL, update it directly
      if (resolvedName.isNotEmpty && (firebaseUser.displayName == null || firebaseUser.displayName!.isEmpty)) {
        await firebaseUser.updateDisplayName(resolvedName);
      }
      if (resolvedPhoto != null && resolvedPhoto.isNotEmpty && (firebaseUser.photoURL == null || firebaseUser.photoURL!.isEmpty)) {
        await firebaseUser.updatePhotoURL(resolvedPhoto);
      }

      return await _fetchOrBootstrapProfile(
        firebaseUser.uid,
        fallbackEmail: resolvedEmail,
        fallbackName: resolvedName.isNotEmpty ? resolvedName : null,
        fallbackPhotoUrl: resolvedPhoto,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('cancelled');
      }
      throw const AuthFailure('unknown');
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  /// Links a Google account onto the CURRENTLY SIGNED-IN user (e.g. an
  /// existing email/password account), so they can sign in either way
  /// afterward.
  Future<void> linkGoogleAccount() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw const AuthFailure('unknown');
    try {
      await _ensureGoogleInitialized();
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure('unknown');
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await currentUser.linkWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('cancelled');
      }
      throw const AuthFailure('unknown');
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  /// Unlinks Google from the current account. Firebase itself refuses
  /// this if it would leave the account with zero sign-in methods, but
  /// double-check anyway for a clearer in-app message.
  Future<void> unlinkGoogleAccount() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw const AuthFailure('unknown');
    if (currentUser.providerData.length <= 1) {
      throw const AuthFailure('last-sign-in-method');
    }
    try {
      await currentUser.unlink(GoogleAuthProvider.PROVIDER_ID);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  bool get hasGoogleLinked =>
      _auth.currentUser?.providerData.any(
        (p) => p.providerId == GoogleAuthProvider.PROVIDER_ID,
      ) ??
      false;

  bool get hasPasswordLinked =>
      _auth.currentUser?.providerData.any(
        (p) => p.providerId == EmailAuthProvider.PROVIDER_ID,
      ) ??
      false;

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.sendEmailVerification();
  }

  /// Firebase caches `emailVerified` on the client — this forces a
  /// fresh read from the server so tapping "I've verified" after
  /// clicking the email link actually reflects the real state instead
  /// of a stale `false`.
  Future<bool> refreshEmailVerifiedStatus() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<AppUser?> fetchProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();
    if (!snapshot.exists) {
      final current = _auth.currentUser;
      if (current != null && current.uid == uid) {
        return await _fetchOrBootstrapProfile(
          uid,
          fallbackEmail: current.email ?? '',
          fallbackName: current.displayName,
          fallbackPhotoUrl: current.photoURL,
        );
      }
      return null;
    }

    final user = AppUser.fromFirestore(uid, snapshot.data()!);
    final current = _auth.currentUser;
    if (current != null && current.uid == uid) {
      final nameEmpty = user.fullName.isEmpty && (current.displayName?.trim().isNotEmpty == true);
      final emailEmpty = user.email.isEmpty && (current.email?.trim().isNotEmpty == true);
      final photoEmpty = (user.photoUrl == null || user.photoUrl!.isEmpty) && (current.photoURL?.trim().isNotEmpty == true);

      if (nameEmpty || emailEmpty || photoEmpty) {
        final healed = user.copyWith(
          fullName: nameEmpty ? current.displayName!.trim() : user.fullName,
          email: emailEmpty ? current.email!.trim().toLowerCase() : user.email,
          photoUrl: photoEmpty ? current.photoURL!.trim() : user.photoUrl,
        );
        _users.doc(uid).set(healed.toFirestore(), SetOptions(merge: true));
        return healed;
      }
    }
    return user;
  }

  Future<void> updateProfile(AppUser user) {
    return _users
        .doc(user.uid)
        .set(user.toFirestore(), SetOptions(merge: true));
  }

  /// Keeps `FirebaseAuth.currentUser.displayName`/`.photoURL` in sync
  /// with the Firestore profile. Several other features (post
  /// authorship, comment author names, community creator names) read
  /// the FirebaseAuth copy directly rather than re-fetching the
  /// Firestore doc every time — without this, editing your name in
  /// Profile would silently leave new posts/comments showing the old
  /// name until the next full sign-in.
  Future<void> updateAuthProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;
    if (displayName != null) await user.updateDisplayName(displayName);
    if (photoUrl != null) await user.updatePhotoURL(photoUrl);
  }

  Future<void> updateNearbyAlertPrefs(
    String uid, {
    required bool enabled,
    required int radiusKm,
    GeoPoint? homeGeoPoint,
  }) {
    return _users.doc(uid).set({
      'nearbyAlertsEnabled': enabled,
      'notifyRadiusKm': radiusKm,
      'homeGeoPoint': ?homeGeoPoint,
    }, SetOptions(merge: true));
  }

  /// Defensive fallback: if a user exists in Firebase Auth (e.g. created
  /// outside the app, or a Firestore write failed mid-registration) but
  /// has no Firestore profile yet, create a minimal one instead of
  /// crashing the login flow. Also auto-heals any missing fields.
  Future<AppUser> _fetchOrBootstrapProfile(
    String uid, {
    required String fallbackEmail,
    String? fallbackName,
    String? fallbackPhotoUrl,
  }) async {
    final snapshot = await _users.doc(uid).get();
    if (snapshot.exists) {
      final existing = AppUser.fromFirestore(uid, snapshot.data()!);
      final nameToSet = (existing.fullName.isEmpty && fallbackName != null && fallbackName.trim().isNotEmpty)
          ? fallbackName.trim()
          : existing.fullName;
      final emailToSet = (existing.email.isEmpty && fallbackEmail.trim().isNotEmpty)
          ? fallbackEmail.trim().toLowerCase()
          : existing.email;
      final photoToSet = (existing.photoUrl == null || existing.photoUrl!.isEmpty)
          ? (fallbackPhotoUrl != null && fallbackPhotoUrl.isNotEmpty ? fallbackPhotoUrl : existing.photoUrl)
          : existing.photoUrl;

      if (nameToSet != existing.fullName || emailToSet != existing.email || photoToSet != existing.photoUrl) {
        final updated = existing.copyWith(
          fullName: nameToSet,
          email: emailToSet,
          photoUrl: photoToSet,
        );
        await updateProfile(updated);
        await updateAuthProfile(displayName: updated.fullName, photoUrl: updated.photoUrl);
        return updated;
      }
      return existing;
    }

    final bootstrapped = AppUser(
      uid: uid,
      fullName: fallbackName?.trim() ?? '',
      email: fallbackEmail.trim().toLowerCase(),
      photoUrl: fallbackPhotoUrl,
    );
    await _users
        .doc(uid)
        .set(bootstrapped.toFirestore(), SetOptions(merge: true));
    await updateAuthProfile(
      displayName: bootstrapped.fullName.isNotEmpty ? bootstrapped.fullName : null,
      photoUrl: bootstrapped.photoUrl,
    );
    return bootstrapped;
  }

  Future<void> updateEmail(String newEmail) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('unknown');
    try {
      await user.verifyBeforeUpdateEmail(newEmail.trim().toLowerCase());
      await _users.doc(user.uid).update({'email': newEmail.trim().toLowerCase()});
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw const AuthFailure('unknown');
    try {
      final cred = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('unknown');
    try {
      if (password != null && password.isNotEmpty && user.email != null) {
        final cred = EmailAuthProvider.credential(email: user.email!, password: password);
        await user.reauthenticateWithCredential(cred);
      }
      final uid = user.uid;
      await _users.doc(uid).delete();
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }
}
