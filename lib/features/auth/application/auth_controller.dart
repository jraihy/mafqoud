import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/data/auth_repository.dart';
import 'package:mafqud/features/auth/data/email_eligibility_repository.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/features/auth/domain/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);
final emailEligibilityRepositoryProvider = Provider<EmailEligibilityRepository>(
  (ref) => EmailEligibilityRepository(),
);

/// Fires whenever Supabase Auth changes (sign-in, sign-out,
/// token refresh). This is what routing (`main.dart`) should watch.
final supabaseUserStreamProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// The signed-in user's Supabase profile row.
final currentUserProfileProvider = FutureProvider<AppUser?>((ref) async {
  final user = await ref.watch(supabaseUserStreamProvider.future);
  if (user == null) return null;
  return ref.watch(authRepositoryProvider).fetchProfile(user.id);
});

/// Drives the login/register forms. Kept separate from the profile
/// stream above so a failed sign-in attempt shows a form error instead
/// of tearing down the whole screen.
class AuthFormController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<AuthFailure?> signIn({
    required String email,
    required String password,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected signIn error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }

  Future<AuthFailure?> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref
          .read(emailEligibilityRepositoryProvider)
          .checkEligibility(email);
    } on EmailNotEligibleException catch (e, stackTrace) {
      final failure = AuthFailure(e.reason);
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected email eligibility error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }

    if (!ref.mounted) return null;

    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            fullName: fullName,
            email: email,
            phone: phone,
            password: password,
          );
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected register error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }

  Future<AuthFailure?> sendPasswordReset(String email) async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected sendPasswordReset error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final authFormControllerProvider =
    AsyncNotifierProvider<AuthFormController, void>(AuthFormController.new);

/// Drives the "Continue with Google" button on the login/register
/// screens.
class GoogleSignInController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<AuthFailure?> signIn() async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) {
        return failure.code == 'cancelled' ? null : failure;
      }
      if (failure.code == 'cancelled') {
        state = const AsyncData(null);
        return null;
      }
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected Google sign-in error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }
}

final googleSignInControllerProvider =
    AsyncNotifierProvider<GoogleSignInController, void>(
      GoogleSignInController.new,
    );

/// Drives linking/unlinking Google on the ALREADY signed-in user, from
/// the Profile screen's "Linked Accounts" section.
class LinkedAccountsController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<AuthFailure?> linkGoogle() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).linkGoogleAccount();
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) {
        return failure.code == 'cancelled' ? null : failure;
      }
      if (failure.code == 'cancelled') {
        state = const AsyncData(null);
        return null;
      }
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected linkGoogle error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }

  Future<AuthFailure?> unlinkGoogle() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).unlinkGoogleAccount();
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Unexpected unlinkGoogle error: $error');
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }
}

final linkedAccountsControllerProvider =
    AsyncNotifierProvider<LinkedAccountsController, void>(
      LinkedAccountsController.new,
    );

/// Drives the "please verify your email" pending screen: resending the
/// link, and re-checking whether the user has clicked it yet.
class EmailVerificationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> resend({
    String? email,
    OtpType type = OtpType.signup,
  }) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .resendVerificationEmail(email: email, type: type),
    );
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> refreshStatus() {
    return ref.read(authRepositoryProvider).refreshEmailVerifiedStatus();
  }
}

final emailVerificationControllerProvider =
    AsyncNotifierProvider<EmailVerificationController, void>(
      EmailVerificationController.new,
    );
