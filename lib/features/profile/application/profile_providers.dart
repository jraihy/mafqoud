import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/features/profile/data/user_storage_repository.dart';

final userStorageRepositoryProvider = Provider<UserStorageRepository>(
  (ref) => UserStorageRepository(),
);

/// Riverpod family provider for looking up a member's profile by UID.
final userProfileByUidProvider =
    FutureProvider.family<AppUser?, String>((ref, uid) async {
  if (uid.isEmpty) return null;
  return ref.watch(authRepositoryProvider).fetchProfile(uid);
});

class UpdateProfileController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> submit({
    String? fullName,
    String? phone,
    String? profession,
    String? address,
    String? education,
    File? newAvatar,
  }) async {
    final storageRepo = ref.read(userStorageRepositoryProvider);
    final authRepo = ref.read(authRepositoryProvider);

    String? uid;
    try {
      final streamUser = await ref.read(supabaseUserStreamProvider.future);
      uid = streamUser?.id ?? authRepo.currentUser?.id;
    } catch (_) {
      uid = authRepo.currentUser?.id;
    }
    if (!ref.mounted) return false;
    if (uid == null) return false;

    final currentProfile = await ref
        .read(currentUserProfileProvider.future)
        .catchError((_) => null);
    if (!ref.mounted) return false;
    if (currentProfile == null) return false;

    final resolvedUid = uid;
    state = const AsyncLoading();
    String? uploadedPhotoUrl;
    final result = await AsyncValue.guard(() async {
      String? photoUrl = currentProfile.photoUrl;
      if (newAvatar != null) {
        photoUrl = await storageRepo.uploadAvatar(
          uid: resolvedUid,
          file: newAvatar,
        );
        uploadedPhotoUrl = photoUrl;
      }

      // Null means "leave unchanged" — callers that only touch the
      // avatar (e.g. the post-registration profile-setup step) don't
      // need to know or re-pass the current name/phone just to avoid
      // accidentally blanking them out.
      final updated = currentProfile.copyWith(
        fullName: fullName?.trim() ?? currentProfile.fullName,
        phone: phone?.trim() ?? currentProfile.phone,
        profession: profession?.trim() ?? currentProfile.profession,
        address: address?.trim() ?? currentProfile.address,
        education: education?.trim() ?? currentProfile.education,
        photoUrl: photoUrl,
      );

      await authRepo.updateProfile(updated);
      await authRepo.updateAuthProfile(
        displayName: updated.fullName,
        photoUrl: photoUrl,
      );
    });

    if (!ref.mounted) {
      if (result.hasError && uploadedPhotoUrl != null) {
        try {
          await storageRepo.deleteByUrl(uploadedPhotoUrl!);
        } catch (e) {
          debugPrint('Failed to clean up uploaded avatar after dispose: $e');
        }
      }
      return !result.hasError;
    }

    state = result;

    if (!result.hasError) {
      ref.invalidate(currentUserProfileProvider);
      if (newAvatar != null &&
          currentProfile.photoUrl != null &&
          currentProfile.photoUrl != uploadedPhotoUrl) {
        try {
          await storageRepo.deleteByUrl(currentProfile.photoUrl!);
        } catch (e) {
          debugPrint('Failed to delete previous avatar: $e');
        }
      }
    } else if (uploadedPhotoUrl != null) {
      try {
        await storageRepo.deleteByUrl(uploadedPhotoUrl!);
      } catch (e) {
        debugPrint('Failed to roll back uploaded avatar: $e');
      }
    }
    if (!ref.mounted) return !result.hasError;
    return !result.hasError;
  }

  Future<AuthFailure?> requestEmailChange(String email) async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).updateEmail(email);
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure, stackTrace) {
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    } catch (error, stackTrace) {
      debugPrint('Profile email change request failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      const failure = AuthFailure('unknown');
      if (!ref.mounted) return failure;
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }
}

final updateProfileControllerProvider =
    AsyncNotifierProvider<UpdateProfileController, void>(
      UpdateProfileController.new,
    );
