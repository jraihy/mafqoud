import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/data/communities_repository.dart';
import 'package:mafqud/features/communities/data/community_storage_repository.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';

final communitiesRepositoryProvider = Provider<CommunitiesRepository>((ref) => CommunitiesRepository());
final communityStorageRepositoryProvider = Provider<CommunityStorageRepository>((ref) => CommunityStorageRepository());

final allCommunitiesStreamProvider = StreamProvider<List<Community>>((ref) {
  return ref.watch(communitiesRepositoryProvider).watchAll();
});

final communityByIdProvider = StreamProvider.autoDispose.family<Community?, String>((ref, id) {
  return ref.watch(communitiesRepositoryProvider).watchById(id);
});

final communityMembersProvider = StreamProvider.autoDispose.family<List<CommunityMember>, String>((ref, communityId) {
  return ref.watch(communitiesRepositoryProvider).watchMembers(communityId);
});

/// Ids of every community the signed-in user has joined — an empty,
/// static stream (not an error) when signed out, so the UI can just
/// treat "not joined" uniformly instead of special-casing auth state.
final joinedCommunityIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(firebaseUserStreamProvider).value?.uid;
  if (uid == null) return Stream.value(<String>{});
  return ref.watch(communitiesRepositoryProvider).watchJoinedCommunityIds(uid).handleError((_) => <String>{});
});

class CreateCommunityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> submit({required String name, required String description, File? coverImage}) async {
    final firebaseUser = ref.read(firebaseUserStreamProvider).value;
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    if (firebaseUser == null || cleanName.isEmpty || cleanName.length > 80 || cleanDescription.length > 1000) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final repo = ref.read(communitiesRepositoryProvider);
      final id = repo.newCommunityId();

      String? imageUrl;
      try {
        if (coverImage != null) {
          imageUrl = await ref.read(communityStorageRepositoryProvider).uploadCoverImage(communityId: id, file: coverImage);
        }

        final displayName = firebaseUser.displayName?.trim().isNotEmpty == true ? firebaseUser.displayName!.trim() : 'You';

        await repo.create(
          Community(
            id: id,
            name: cleanName,
            description: cleanDescription,
            creatorUid: firebaseUser.uid,
            adminUids: [firebaseUser.uid],
            memberCount: 0,
            createdAt: DateTime.now(),
            imageUrl: imageUrl,
            rules: Community.defaultRules(true),
          ),
        );

        // Creator joins through the exact same path as everyone else so
        // the member counter and membership document stay consistent.
        await repo.join(
          id,
          CommunityMember(
            uid: firebaseUser.uid,
            displayName: displayName,
            joinedAt: DateTime.now(),
            photoUrl: firebaseUser.photoURL,
          ),
        );
      } catch (error, stackTrace) {
        try {
          await _deleteCommunityArtifacts(repo, id, imageUrl);
        } catch (_) {}
        Error.throwWithStackTrace(error, stackTrace);
      }
    });

    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<void> _deleteCommunityArtifacts(CommunitiesRepository repo, String id, String? imageUrl) async {
    await repo.delete(id);
    if (imageUrl != null) {
      await ref.read(communityStorageRepositoryProvider).deleteByUrl(imageUrl);
    }
  }
}

final createCommunityControllerProvider = AsyncNotifierProvider<CreateCommunityController, void>(CreateCommunityController.new);

class CommunityRulesController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> updateRules(String communityId, List<String> rules) async {
    final uid = ref.read(firebaseUserStreamProvider).value?.uid;
    if (uid == null) return false;

    // Security check: Verify user is creator or admin of THIS specific community
    final community = await ref.read(communitiesRepositoryProvider).watchById(communityId).first;
    if (community == null || !community.isAdmin(uid)) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(communitiesRepositoryProvider).updateRules(communityId, rules);
    });
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }
}

final communityRulesControllerProvider = AsyncNotifierProvider<CommunityRulesController, void>(CommunityRulesController.new);

class DeleteCommunityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> deleteCommunity({required String communityId, String? imageUrl}) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final repo = ref.read(communitiesRepositoryProvider);
      await repo.delete(communityId);
      if (imageUrl != null && imageUrl.isNotEmpty) {
        try {
          await ref.read(communityStorageRepositoryProvider).deleteByUrl(imageUrl);
        } catch (_) {}
      }
    });
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }
}

final deleteCommunityControllerProvider = AsyncNotifierProvider<DeleteCommunityController, void>(DeleteCommunityController.new);

class JoinLeaveController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggle({required String communityId, required bool currentlyJoined}) async {
    final firebaseUser = ref.read(firebaseUserStreamProvider).value;
    if (firebaseUser == null) return;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final repo = ref.read(communitiesRepositoryProvider);
      if (currentlyJoined) {
        await repo.leave(communityId, firebaseUser.uid);
      } else {
        final displayName = firebaseUser.displayName?.trim().isNotEmpty == true ? firebaseUser.displayName!.trim() : 'Member';
        await repo.join(
          communityId,
          CommunityMember(uid: firebaseUser.uid, displayName: displayName, joinedAt: DateTime.now(), photoUrl: firebaseUser.photoURL),
        );
      }
    });
    state = result.hasError ? result : const AsyncData(null);
  }
}

final joinLeaveControllerProvider = AsyncNotifierProvider<JoinLeaveController, void>(JoinLeaveController.new);

class AdminController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> promote(String communityId, String targetUid) async {
    final myUid = ref.read(firebaseUserStreamProvider).value?.uid;
    if (myUid == null) return false;
    final community = await ref.read(communitiesRepositoryProvider).watchById(communityId).first;
    if (community == null || !community.isAdmin(myUid)) return false;

    await ref.read(communitiesRepositoryProvider).promoteToAdmin(communityId, targetUid);
    return true;
  }

  Future<bool> demote(String communityId, String targetUid) async {
    final myUid = ref.read(firebaseUserStreamProvider).value?.uid;
    if (myUid == null) return false;
    final community = await ref.read(communitiesRepositoryProvider).watchById(communityId).first;
    if (community == null || !community.isAdmin(myUid)) return false;
    if (targetUid == community.creatorUid) return false;

    await ref.read(communitiesRepositoryProvider).demoteAdmin(communityId, targetUid);
    return true;
  }

  Future<bool> removeMember(String communityId, String targetUid) async {
    final myUid = ref.read(firebaseUserStreamProvider).value?.uid;
    if (myUid == null) return false;
    final community = await ref.read(communitiesRepositoryProvider).watchById(communityId).first;
    if (community == null || !community.isAdmin(myUid)) return false;
    if (targetUid == community.creatorUid) return false;

    await ref.read(communitiesRepositoryProvider).leave(communityId, targetUid);
    return true;
  }
}

final adminControllerProvider = AsyncNotifierProvider<AdminController, void>(AdminController.new);

/// Recipients selectable for a "specific members" post — every unique
/// member (excluding yourself) across every community you've joined.
/// There's no general "search all users" feature (Firestore rules only
/// let a client read its own `users/{uid}` doc), so this is the
/// realistic, still-genuine pool of people you actually share a
/// community with, using data the app already has.
final reachableRecipientsProvider = FutureProvider<List<CommunityMember>>((ref) async {
  final myUid = ref.watch(firebaseUserStreamProvider).value?.uid;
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

  final result = merged.values.toList()..sort((a, b) => a.displayName.compareTo(b.displayName));
  return result;
});
