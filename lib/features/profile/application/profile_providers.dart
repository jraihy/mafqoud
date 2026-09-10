import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/profile/data/user_storage_repository.dart';

final userStorageRepositoryProvider = Provider<UserStorageRepository>((ref) => UserStorageRepository());

class UpdateProfileController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> submit({String? fullName, String? phone, File? newAvatar}) async {
    final firebaseUser = ref.read(firebaseUserStreamProvider).value;
    final currentProfile = ref.read(currentUserProfileProvider).value;
    if (firebaseUser == null || currentProfile == null) return false;

    state = const AsyncLoading();
    String? uploadedPhotoUrl;
    final result = await AsyncValue.guard(() async {
      String? photoUrl = currentProfile.photoUrl;
      if (newAvatar != null) {
        photoUrl = await ref.read(userStorageRepositoryProvider).uploadAvatar(uid: firebaseUser.uid, file: newAvatar);
        uploadedPhotoUrl = photoUrl;
      }

      // Null means "leave unchanged" — callers that only touch the
      // avatar (e.g. the post-registration profile-setup step) don't
      // need to know or re-pass the current name/phone just to avoid
      // accidentally blanking them out.
      final updated = currentProfile.copyWith(
        fullName: fullName?.trim() ?? currentProfile.fullName,
        phone: phone?.trim() ?? currentProfile.phone,
        photoUrl: photoUrl,
      );

      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.updateProfile(updated);
      await authRepo.updateAuthProfile(displayName: updated.fullName, photoUrl: photoUrl);
    });

    if (!result.hasError) {
      ref.invalidate(currentUserProfileProvider);
      if (newAvatar != null && currentProfile.photoUrl != null && currentProfile.photoUrl != uploadedPhotoUrl) {
        await ref.read(userStorageRepositoryProvider).deleteByUrl(currentProfile.photoUrl!);
      }
    } else if (uploadedPhotoUrl != null) {
      await ref.read(userStorageRepositoryProvider).deleteByUrl(uploadedPhotoUrl!);
    }
    return !result.hasError;
  }
}

final updateProfileControllerProvider = AsyncNotifierProvider<UpdateProfileController, void>(UpdateProfileController.new);
