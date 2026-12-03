import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/data/communities_repository.dart';
import 'package:mafqud/features/communities/data/community_storage_repository.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';

final communitiesRepositoryProvider = Provider<CommunitiesRepository>(
  (ref) => CommunitiesRepository(),
);
final communityStorageRepositoryProvider = Provider<CommunityStorageRepository>(
  (ref) => CommunityStorageRepository(),
);

final allCommunitiesStreamProvider = StreamProvider<List<Community>>((ref) {
  return ref.watch(communitiesRepositoryProvider).watchAll();
});

final communityByIdProvider = StreamProvider.autoDispose
    .family<Community?, String>((ref, id) {
      return ref.watch(communitiesRepositoryProvider).watchById(id);
    });

final communityMembersProvider = StreamProvider.autoDispose
    .family<List<CommunityMember>, String>((ref, communityId) {
      return ref.watch(communitiesRepositoryProvider).watchMembers(communityId);
    });

/// Ids of every community the signed-in user has joined — an empty,
/// static stream (not an error) when signed out, so the UI can just
/// treat "not joined" uniformly instead of special-casing auth state.
final joinedCommunityIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(supabaseUserStreamProvider).value?.id;
  if (uid == null) return Stream.value(<String>{});
  return ref.watch(communitiesRepositoryProvider).watchJoinedCommunityIds(uid);
});

class CreateCommunityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> submit({
    required String name,
    required String description,
    File? coverImage,
  }) async {
    if (state.isLoading) return false;
    final authUser = ref.read(supabaseUserStreamProvider).value;
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    if (authUser == null ||
        cleanName.isEmpty ||
        cleanName.length > 80 ||
        cleanDescription.length > 1000) {
      return false;
    }

    final profile = ref.read(currentUserProfileProvider).value;
    final profileName = profile?.fullName.trim() ?? '';
    final authName = authUser.fullName.trim();
    final displayName = profileName.isNotEmpty
        ? profileName
        : (authName.isNotEmpty ? authName : 'Member');
    final photoUrl = (profile?.photoUrl?.trim().isNotEmpty ?? false)
        ? profile!.photoUrl
        : authUser.photoUrl;
    final isAr = ref.read(isArabicProvider);

    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final storageRepo = ref.read(communityStorageRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      final id = repo.newCommunityId();

      String? imageUrl;
      try {
        await repo.create(
          Community(
            id: id,
            name: cleanName,
            description: cleanDescription,
            creatorUid: authUser.id,
            adminUids: [authUser.id],
            memberCount: 0,
            createdAt: DateTime.now(),
            imageUrl: imageUrl,
            rules: Community.defaultRules(isAr),
          ),
        );

        if (coverImage != null) {
          imageUrl = await storageRepo.uploadCoverImage(
            communityId: id,
            file: coverImage,
          );
          await repo.updateImage(id, imageUrl);
        }

        // Creator joins through the exact same path as everyone else so
        // the member counter and membership document stay consistent.
        await repo.join(
          id,
          CommunityMember(
            uid: authUser.id,
            displayName: displayName,
            joinedAt: DateTime.now(),
            photoUrl: photoUrl,
          ),
        );
      } catch (error, stackTrace) {
        try {
          await _deleteCommunityArtifacts(repo, storageRepo, id, imageUrl);
        } catch (cleanupError) {
          debugPrint('Community rollback cleanup failed: $cleanupError');
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    });

    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<void> _deleteCommunityArtifacts(
    CommunitiesRepository repo,
    CommunityStorageRepository storageRepo,
    String id,
    String? imageUrl,
  ) async {
    await repo.delete(id);
    if (imageUrl != null) {
      await storageRepo.deleteByUrl(imageUrl);
    }
  }
}

final createCommunityControllerProvider =
    AsyncNotifierProvider<CreateCommunityController, void>(
      CreateCommunityController.new,
    );

class CommunityRulesController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> updateRules(String communityId, List<String> rules) async {
    if (state.isLoading) return false;
    final uid = ref.read(supabaseUserStreamProvider).value?.id;
    if (uid == null) return false;

    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      // Security check: Verify user is creator or admin of THIS specific community
      final community = await repo.fetchByIdOnce(communityId);
      if (community == null || !community.isAdmin(uid)) {
        throw StateError('Not authorized to update community rules.');
      }
      await repo.updateRules(communityId, rules);
    });
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }
}

final communityRulesControllerProvider =
    AsyncNotifierProvider<CommunityRulesController, void>(
      CommunityRulesController.new,
    );

class DeleteCommunityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> deleteCommunity({
    required String communityId,
    String? imageUrl,
  }) async {
    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final storageRepo = ref.read(communityStorageRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      await repo.delete(communityId);
      if (imageUrl != null && imageUrl.isNotEmpty) {
        try {
          await storageRepo.deleteByUrl(imageUrl);
        } catch (cleanupError) {
          debugPrint('Community cover cleanup failed: $cleanupError');
        }
      }
    });
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }
}

final deleteCommunityControllerProvider =
    AsyncNotifierProvider<DeleteCommunityController, void>(
      DeleteCommunityController.new,
    );

class JoinLeaveController extends AsyncNotifier<void> {
  final Set<String> _inFlight = <String>{};

  bool isPending(String communityId) => _inFlight.contains(communityId);

  @override
  Future<void> build() async {}

  Future<bool> toggle({
    required String communityId,
    required bool currentlyJoined,
  }) async {
    if (_inFlight.contains(communityId) || state.isLoading) return false;
    final authUser = ref.read(supabaseUserStreamProvider).value;
    if (authUser == null) return false;

    final profile = ref.read(currentUserProfileProvider).value;
    final profileName = profile?.fullName.trim() ?? '';
    final authName = authUser.fullName.trim();
    final displayName = profileName.isNotEmpty
        ? profileName
        : (authName.isNotEmpty ? authName : 'Member');
    final photoUrl = (profile?.photoUrl?.trim().isNotEmpty ?? false)
        ? profile!.photoUrl
        : authUser.photoUrl;

    _inFlight.add(communityId);
    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    try {
      final result = await AsyncValue.guard(() async {
        if (currentlyJoined) {
          final community = await repo.fetchByIdOnce(communityId);
          if (community != null && community.creatorUid == authUser.id) {
            throw StateError('Community creator cannot leave the community.');
          }
          if (community != null && community.adminUids.contains(authUser.id)) {
            await repo.demoteAdmin(communityId, authUser.id);
          }
          await repo.leave(communityId, authUser.id);
        } else {
          await repo.join(
            communityId,
            CommunityMember(
              uid: authUser.id,
              displayName: displayName,
              joinedAt: DateTime.now(),
              photoUrl: photoUrl,
            ),
          );
        }
      });
      if (!ref.mounted) return !result.hasError;
      state = result.hasError ? result : const AsyncData(null);
      return !result.hasError;
    } finally {
      _inFlight.remove(communityId);
    }
  }
}

final joinLeaveControllerProvider =
    AsyncNotifierProvider<JoinLeaveController, void>(JoinLeaveController.new);

class AdminController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> promote(String communityId, String targetUid) async {
    if (state.isLoading) return false;
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) return false;

    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      final community = await repo.fetchByIdOnce(communityId);
      if (community == null || !community.isAdmin(myUid)) {
        throw StateError('Not authorized to promote members.');
      }
      await repo.promoteToAdmin(communityId, targetUid);
    });
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> demote(String communityId, String targetUid) async {
    if (state.isLoading) return false;
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) return false;

    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      final community = await repo.fetchByIdOnce(communityId);
      if (community == null || !community.isAdmin(myUid)) {
        throw StateError('Not authorized to demote admins.');
      }
      if (targetUid == community.creatorUid) {
        throw StateError('Cannot demote community creator.');
      }
      await repo.demoteAdmin(communityId, targetUid);
    });
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> removeMember(String communityId, String targetUid) async {
    if (state.isLoading) return false;
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) return false;

    state = const AsyncLoading();
    final repo = ref.read(communitiesRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      final community = await repo.fetchByIdOnce(communityId);
      if (community == null || !community.isAdmin(myUid)) {
        throw StateError('Not authorized to remove members.');
      }
      if (targetUid == community.creatorUid) {
        throw StateError('Cannot remove community creator.');
      }
      if (community.adminUids.contains(targetUid)) {
        await repo.demoteAdmin(communityId, targetUid);
      }
      await repo.removeMember(communityId, targetUid);
    });
    if (!ref.mounted) return !result.hasError;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }
}

final adminControllerProvider = AsyncNotifierProvider<AdminController, void>(
  AdminController.new,
);

/// Recipients selectable for a "specific members" post — every unique
/// member (excluding yourself) across every community you've joined.
/// There's no general "search all users" feature, so this is the
/// realistic, still-genuine pool of people you actually share a
/// community with, using data the app already has.
final reachableRecipientsProvider = FutureProvider<List<CommunityMember>>((
  ref,
) async {
  final myUid = ref.watch(supabaseUserStreamProvider).value?.id;
  if (myUid == null) return const [];

  final joinedIds = await ref.watch(joinedCommunityIdsProvider.future);
  if (joinedIds.isEmpty) return const [];

  final repo = ref.watch(communitiesRepositoryProvider);
  final memberLists = await Future.wait(joinedIds.map(repo.fetchMembersOnce));

  final merged = <String, CommunityMember>{};
  for (final list in memberLists) {
    for (final member in list) {
      if (member.uid != myUid) merged[member.uid] = member;
    }
  }

  final result = merged.values.toList()
    ..sort((a, b) => a.displayName.compareTo(b.displayName));
  return result;
});
