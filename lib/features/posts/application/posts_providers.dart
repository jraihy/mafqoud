import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/services/posts_cache_store.dart';
import 'package:mafqud/core/utils/search_keywords.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/posts/data/posts_repository.dart';
import 'package:mafqud/features/posts/data/storage_repository.dart';

final postsRepositoryProvider = Provider<PostsRepository>(
  (ref) => PostsRepository(),
);
final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => StorageRepository(),
);

/// Realtime public feed. Category/status *chip* filtering happens
/// client-side over this stream (cheap, no extra reads) — but a typed
/// search query goes through [searchResultsProvider] instead, which
/// hits Supabase directly so it covers the whole collection, not just
/// whatever's already streamed in here.
final publicFeedProvider = StreamProvider<List<ReportPost>>((ref) {
  final joinedCommunityIds =
      ref.watch(joinedCommunityIdsProvider).value ?? const <String>{};
  return ref
      .watch(postsRepositoryProvider)
      .watchHomeFeed(joinedCommunityIds)
      .map((posts) {
        unawaited(PostsCacheStore.instance.savePublicPosts(posts));
        return posts;
      });
});

final cachedPublicPostsProvider = FutureProvider<List<ReportPost>>((ref) {
  return PostsCacheStore.instance.loadPublicPosts();
});

final publicReportStatsProvider = FutureProvider.autoDispose<ReportStats?>((
  ref,
) {
  return ref.read(postsRepositoryProvider).fetchPublicReportStats();
});

final communityReportStatsProvider =
    FutureProvider.autoDispose.family<ReportStats?, String>((
      ref,
      communityId,
    ) {
      return ref
          .read(postsRepositoryProvider)
          .fetchCommunityReportStats(communityId);
    });

/// Server-side search, keyed by the raw query string so Riverpod
/// caches identical searches automatically. Returns `null` for an
/// empty query so callers can distinguish "no query yet" from
/// "searched and found nothing".
final searchResultsProvider =
    FutureProvider.autoDispose.family<List<ReportPost>?, String>((
  ref,
  query,
) async {
  final keywords = SearchKeywords.forQuery(query);
  if (keywords.isEmpty) return null;

  final results = await ref
      .read(postsRepositoryProvider)
      .searchPublic(keywords: keywords);

  // Supabase's array overlap is "any of these words appear", not
  // ranked — sort client-side by how many query words actually
  // matched so a post matching 3/3 words outranks one matching 1/3.
  final queryWords = keywords.toSet();
  int score(ReportPost p) {
    final postWords = SearchKeywords.forPost(
      title: p.title,
      body: p.body,
      location: p.location,
      category: p.category,
      status: p.status,
    ).toSet();
    return postWords.intersection(queryWords).length;
  }

  final sorted = [...results]..sort((a, b) => score(b).compareTo(score(a)));
  return sorted;
});

/// "This might be it" — posts of the opposite status sharing keywords
/// with the given post. This is the app's core value proposition: the
/// person who found something and the person who lost it, connected
/// automatically instead of relying on both stumbling onto the same
/// post by chance.
///
/// Keyed by postId (a plain String) rather than the whole [ReportPost]
/// object — a fresh `ReportPost` instance is built on every realtime
/// snapshot even when nothing changed, which would otherwise defeat
/// Riverpod's family caching and re-run the match query constantly.
final possibleMatchesProvider = FutureProvider.autoDispose
    .family<List<ReportPost>, String>((ref, postId) async {
      final repo = ref.read(postsRepositoryProvider);
      final post = await repo.fetchById(postId);
      if (post == null || post.status == PostStatus.announcement) {
        return const [];
      }

      final keywords = SearchKeywords.forPost(
        title: post.title,
        body: post.body,
        location: post.location,
        category: post.category,
        status: post.status,
      );
      final opposite = post.status == PostStatus.missing
          ? PostStatus.found
          : PostStatus.missing;
      return repo.findPossibleMatches(
        excludePostId: post.id,
        keywords: keywords,
        oppositeOf: opposite,
      );
    });

final postsForCommunityProvider = StreamProvider.autoDispose
    .family<List<ReportPost>, String>((ref, communityId) {
      return ref.watch(postsRepositoryProvider).watchForCommunity(communityId);
    });

final postByIdProvider = StreamProvider.autoDispose.family<ReportPost?, String>(
  (ref, postId) {
    return ref.watch(postsRepositoryProvider).watchById(postId);
  },
);

final myPostsProvider = StreamProvider<List<ReportPost>>((ref) {
  final uid = ref.watch(
    supabaseUserStreamProvider.select((s) => s.value?.id),
  );
  if (uid == null) return Stream.value(const <ReportPost>[]);
  return ref.watch(postsRepositoryProvider).watchOwnedBy(uid);
});

/// The user’s private reading list. It stays separate from likes: saving a
/// report is a quiet follow-up action and never notifies its owner.
final savedPostIdsProvider = StreamProvider<List<String>>((ref) {
  final uid = ref.watch(
    supabaseUserStreamProvider.select((s) => s.value?.id),
  );
  if (uid == null) return Stream.value(const <String>[]);
  return ref.watch(postsRepositoryProvider).watchSavedPostIds(uid);
});

/// Batched lookup for the user's saved posts, avoiding N+1 realtime streams.
final savedPostsProvider = FutureProvider.autoDispose<List<ReportPost>>((
  ref,
) async {
  final ids = await ref.watch(savedPostIdsProvider.future);
  if (ids.isEmpty) return const <ReportPost>[];
  return ref.read(postsRepositoryProvider).fetchByIds(ids);
});

class SavePostController extends AsyncNotifier<void> {
  final Set<String> _inFlight = <String>{};

  @override
  Future<void> build() async {}

  Future<bool> toggle({
    required String postId,
    required bool currentlySaved,
  }) async {
    final uid = ref.read(supabaseUserStreamProvider).value?.id;
    if (uid == null) return false;
    if (!_inFlight.add(postId)) return true;
    try {
      state = const AsyncLoading();
      final result = await AsyncValue.guard(
        () => ref
            .read(postsRepositoryProvider)
            .setSaved(uid: uid, postId: postId, saved: !currentlySaved),
      );
      if (!ref.mounted) return !result.hasError;
      state = result;
      return !result.hasError;
    } finally {
      _inFlight.remove(postId);
    }
  }
}

final savePostControllerProvider =
    AsyncNotifierProvider<SavePostController, void>(SavePostController.new);

class LikeController extends AsyncNotifier<void> {
  final Set<String> _inFlight = <String>{};

  @override
  Future<void> build() async {}

  Future<bool> toggle(ReportPost post) async {
    final uid = ref.read(supabaseUserStreamProvider).value?.id;
    if (uid == null) return false;
    if (!_inFlight.add(post.id)) return true;
    try {
      final currentlyLiked = post.likedByUser(uid);
      state = const AsyncLoading();
      final result = await AsyncValue.guard(
        () => ref
            .read(postsRepositoryProvider)
            .setLiked(postId: post.id, uid: uid, liked: !currentlyLiked),
      );
      if (!ref.mounted) return !result.hasError;
      state = result;
      return !result.hasError;
    } finally {
      _inFlight.remove(post.id);
    }
  }
}

final likeControllerProvider = AsyncNotifierProvider<LikeController, void>(
  LikeController.new,
);

class DeletePostController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> delete(ReportPost post) async {
    state = const AsyncLoading();
    final postsRepo = ref.read(postsRepositoryProvider);
    final storageRepo = ref.read(storageRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      await postsRepo.deletePost(post.id);
      if (post.imageUrls.isNotEmpty) {
        try {
          await storageRepo.deleteAll(post.imageUrls);
        } catch (cleanupError) {
          debugPrint('Post media cleanup after delete failed: $cleanupError');
        }
      }
    });
    if (!ref.mounted) return !result.hasError;
    state = result;
    return !result.hasError;
  }
}

final deletePostControllerProvider =
    AsyncNotifierProvider<DeletePostController, void>(DeletePostController.new);

class PostResolutionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> setResolution(
    ReportPost post,
    PostResolution resolution, {
    String? closingReason,
  }) async {
    if (post.resolution == resolution && closingReason == null) return true;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(postsRepositoryProvider)
          .updateResolution(
            postId: post.id,
            resolution: resolution,
            closingReason: closingReason,
          ),
    );
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}

final postResolutionControllerProvider =
    AsyncNotifierProvider<PostResolutionController, void>(
      PostResolutionController.new,
    );

/// Draft data collected by the create/edit-post form before submit.
class PostDraft {
  const PostDraft({
    required this.title,
    required this.body,
    required this.category,
    required this.status,
    required this.location,
    required this.phone,
    required this.sharePhone,
    required this.newImageFiles,
    required this.existingImageUrls,
    required this.audience,
    this.communityId,
    this.recipientUserIds = const <String>[],
    this.geoPoint,
    this.commentsOnly = false,
  });

  final String title;
  final String body;
  final PostCategory category;
  final PostStatus status;
  final String location;
  final String phone;

  /// A phone number is written to the public post only after explicit consent.
  final bool sharePhone;
  final List<File> newImageFiles;
  final List<String> existingImageUrls;
  final PostAudience audience;
  final String? communityId;
  final List<String> recipientUserIds;
  final GeoPoint? geoPoint;
  final bool commentsOnly;
}

class CreatePostController extends AsyncNotifier<void> {
  /// Upload progress across all pending images, 0..1. Watched by the
  /// submit button to show a real progress indicator instead of a
  /// generic spinner during potentially slow multi-image uploads.
  late ValueNotifier<double> uploadProgress;

  @override
  Future<void> build() async {
    final notifier = ValueNotifier<double>(0);
    uploadProgress = notifier;
    ref.onDispose(notifier.dispose);
  }

  Future<bool> submit(PostDraft draft, {ReportPost? existingPost}) async {
    final authUser = ref.read(supabaseUserStreamProvider).value;
    if (authUser == null) {
      state = AsyncError('not-signed-in', StackTrace.current);
      return false;
    }

    state = const AsyncLoading();
    final progressNotifier = uploadProgress;
    progressNotifier.value = 0;
    final postsRepo = ref.read(postsRepositoryProvider);
    final storageRepo = ref.read(storageRepositoryProvider);
    final profile = ref.read(currentUserProfileProvider).value;

    final result = await AsyncValue.guard(() async {
      final postId = existingPost?.id ?? postsRepo.newPostId();
      final uploadedUrls = <String>[];

      try {
        for (var i = 0; i < draft.newImageFiles.length; i++) {
          final url = await storageRepo.uploadPostImage(
            uid: authUser.id,
            postId: postId,
            file: draft.newImageFiles[i],
            index: draft.existingImageUrls.length + i,
            onProgress: (p) {
              if (!ref.mounted) return;
              final overallCount = draft.newImageFiles.length;
              progressNotifier.value = overallCount == 0
                  ? 1
                  : (i + p) / overallCount;
            },
          );
          uploadedUrls.add(url);
        }

        final isVerified = profile?.isVerified ?? false;
        final authorName =
            (profile?.fullName != null && profile!.fullName.isNotEmpty)
            ? profile.fullName
            : authUser.fullName;

        final post = ReportPost(
          id: postId,
          ownerUid: authUser.id,
          title: draft.title,
          body: draft.body,
          category: draft.category,
          status: draft.status,
          location: draft.location,
          imageUrls: [...draft.existingImageUrls, ...uploadedUrls],
          createdAt: existingPost?.createdAt ?? DateTime.now(),
          phone: draft.sharePhone ? draft.phone : '',
          reporterName: authorName,
          likedBy: existingPost?.likedBy ?? const [],
          commentsCount: existingPost?.commentsCount ?? 0,
          communityId: draft.audience == PostAudience.community
              ? draft.communityId
              : null,
          audience: draft.audience,
          recipientUserIds: draft.recipientUserIds,
          geoPoint: draft.geoPoint,
          isAuthorVerified: isVerified,
          commentsOnly: draft.commentsOnly,
          viewsCount: existingPost?.viewsCount ?? 0,
          closingReason: existingPost?.closingReason ?? '',
          resolution: existingPost?.resolution ?? PostResolution.open,
          resolvedAt: existingPost?.resolvedAt,
        );

        if (existingPost != null) {
          await postsRepo.updatePost(post);
          final removedUrls = existingPost.imageUrls
              .where((url) => !post.imageUrls.contains(url))
              .toList();
          if (removedUrls.isNotEmpty) {
            try {
              await storageRepo.deleteAll(removedUrls);
            } catch (cleanupError) {
              debugPrint('Removed post image cleanup failed: $cleanupError');
            }
          }
        } else {
          await postsRepo.createPostWithId(post);
        }
        if (ref.mounted) {
          progressNotifier.value = 1;
        }
      } catch (error, stackTrace) {
        if (uploadedUrls.isNotEmpty) {
          try {
            await storageRepo.deleteAll(uploadedUrls);
          } catch (rollbackError) {
            debugPrint('Uploaded post image rollback failed: $rollbackError');
          }
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    });

    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}

final createPostControllerProvider =
    AsyncNotifierProvider<CreatePostController, void>(CreatePostController.new);
