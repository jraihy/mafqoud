import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/features/profile/data/user_storage_repository.dart';

final userStorageRepositoryProvider = Provider<UserStorageRepository>(
  (ref) => UserStorageRepository(),
);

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
    final authUser = ref.read(supabaseUserStreamProvider).value;
    final currentProfile = ref.read(currentUserProfileProvider).value;
    if (authUser == null || currentProfile == null) return false;

    state = const AsyncLoading();
    String? uploadedPhotoUrl;
    final result = await AsyncValue.guard(() async {
      String? photoUrl = currentProfile.photoUrl;
      if (newAvatar != null) {
        photoUrl = await ref
            .read(userStorageRepositoryProvider)
            .uploadAvatar(uid: authUser.id, file: newAvatar);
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

      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.updateProfile(updated);
      await authRepo.updateAuthProfile(
        displayName: updated.fullName,
        photoUrl: photoUrl,
      );
    });
    state = result;

    if (!result.hasError) {
      ref.invalidate(currentUserProfileProvider);
      if (newAvatar != null &&
          currentProfile.photoUrl != null &&
          currentProfile.photoUrl != uploadedPhotoUrl) {
        await ref
            .read(userStorageRepositoryProvider)
            .deleteByUrl(currentProfile.photoUrl!);
      }
    } else if (uploadedPhotoUrl != null) {
      await ref
          .read(userStorageRepositoryProvider)
          .deleteByUrl(uploadedPhotoUrl!);
    }
    return !result.hasError;
  }

  Future<AuthFailure?> requestEmailChange(String email) async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).updateEmail(email);
      state = const AsyncData(null);
      return null;
    } on AuthFailure catch (failure) {
      state = AsyncError(failure, StackTrace.current);
      return failure;
    } on Exception catch (error, stackTrace) {
      debugPrint('Profile email change request failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      const failure = AuthFailure('unknown');
      state = AsyncError(failure, stackTrace);
      return failure;
    }
  }
}

final updateProfileControllerProvider =
    AsyncNotifierProvider<UpdateProfileController, void>(
      UpdateProfileController.new,
    );
