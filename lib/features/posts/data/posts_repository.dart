import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';

class PostsRepository {
  PostsRepository({FirebaseFirestore? firestore}) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _posts => _firestore.collection('posts');

  CollectionReference<Map<String, dynamic>> _savedPosts(String uid) =>
      _firestore.collection('users').doc(uid).collection('savedPosts');

  /// Public feed — public posts, optionally narrowed by status/category.
  /// (Community-scoped and "specific member" posts are fetched with
  /// [watchForCommunity]/[watchForUser] instead, since Firestore can't
  /// express "audience == public OR (audience == community AND
  /// communityId == X)" in a single query without a composite index
  /// per combination.)
  Stream<List<ReportPost>> watchPublicFeed({PostStatus? status, PostCategory? category}) {
    Query<Map<String, dynamic>> query = _posts
        .where('audience', isEqualTo: 'public')
        .orderBy('createdAt', descending: true);
    if (status != null) query = query.where('status', isEqualTo: status.storageValue);
    if (category != null) query = query.where('category', isEqualTo: category.storageValue);
    return query.snapshots().map((snap) => snap.docs.map(ReportPost.fromFirestore).toList());
  }

  /// Merges the public feed with community reports from communities the
  /// signed-in user belongs to. Community reports remain private to members
  /// while also appearing in the user's main feed.
  Stream<List<ReportPost>> watchHomeFeed(Set<String> joinedCommunityIds) {
    final controller = StreamController<List<ReportPost>>.broadcast();
    final publicPosts = <String, ReportPost>{};
    final communityPosts = <String, ReportPost>{};
    final subscriptions = <StreamSubscription<Object?>>[];

    void emit() {
      final merged = <String, ReportPost>{
        ...publicPosts,
        ...communityPosts,
      }.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      controller.add(merged);
    }

    subscriptions.add(
      watchPublicFeed().listen((posts) {
        publicPosts
          ..clear()
          ..addEntries(posts.map((post) => MapEntry(post.id, post)));
        emit();
      }, onError: controller.addError),
    );

    final ids = joinedCommunityIds.toList();
    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.skip(i).take(10).toList();
      final query = _posts
          .where('communityId', whereIn: chunk)
          .orderBy('createdAt', descending: true);
      subscriptions.add(
        query.snapshots().listen((snapshot) {
          communityPosts.removeWhere((_, post) => chunk.contains(post.communityId));
          for (final post in snapshot.docs.map(ReportPost.fromFirestore)) {
            if (post.audience == PostAudience.community) {
              communityPosts[post.id] = post;
            } else {
              communityPosts.remove(post.id);
            }
          }
          emit();
        }, onError: controller.addError),
      );
    }

    controller.onCancel = () async {
      await Future.wait(subscriptions.map((subscription) => subscription.cancel()));
      await controller.close();
    };

    return controller.stream;
  }

  Stream<List<ReportPost>> watchForCommunity(String communityId) {
    return _posts
        .where('communityId', isEqualTo: communityId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ReportPost.fromFirestore).toList());
  }

  Stream<List<ReportPost>> watchOwnedBy(String uid) {
    return _posts
        .where('ownerUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ReportPost.fromFirestore).toList());
  }

  Future<String> createPost(ReportPost post) async {
    final doc = await _posts.add(post.toFirestore());
    return doc.id;
  }

  /// Generates a Firestore-assigned id up front, without writing
  /// anything yet — used so post images can be uploaded to a path
  /// that already contains the final post id before the document
  /// itself is created.
  String newPostId() => _posts.doc().id;

  Future<void> createPostWithId(ReportPost post) {
    return _posts.doc(post.id).set(post.toFirestore());
  }

  Future<void> updatePost(ReportPost post) {
    return _posts.doc(post.id).set(post.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deletePost(String id) {
    return _posts.doc(id).delete();
  }

  /// Records lifecycle changes as server-timestamped events, rather than
  /// trusting a device clock. The owner-only Firestore rule protects this.
  Future<void> updateResolution({
    required String postId,
    required PostResolution resolution,
    String? closingReason,
  }) {
    final payload = <String, dynamic>{
      'resolution': resolution.storageValue,
      'resolvedAt': resolution == PostResolution.open ? FieldValue.delete() : FieldValue.serverTimestamp(),
    };
    if (closingReason != null) {
      payload['closingReason'] = closingReason;
    }
    return _posts.doc(postId).update(payload);
  }

  Stream<ReportPost?> watchById(String id) {
    return _posts.doc(id).snapshots().map((doc) => doc.exists ? ReportPost.fromFirestore(doc) : null);
  }

  /// Real server-side search over the whole `posts` collection (not
  /// just whatever's already loaded on-screen) via `arrayContainsAny`
  /// on the pre-computed `searchKeywords` field. See
  /// `search_keywords.dart` for what this can and can't do.
  Future<List<ReportPost>> searchPublic({
    required List<String> keywords,
    PostStatus? status,
    PostCategory? category,
  }) async {
    if (keywords.isEmpty) return const [];

    Query<Map<String, dynamic>> query = _posts
        .where('audience', isEqualTo: 'public')
        .where('searchKeywords', arrayContainsAny: keywords);
    if (status != null) query = query.where('status', isEqualTo: status.storageValue);
    if (category != null) query = query.where('category', isEqualTo: category.storageValue);

    final snap = await query.orderBy('createdAt', descending: true).limit(40).get();
    return snap.docs.map(ReportPost.fromFirestore).toList();
  }

  /// Candidate "this might be it" posts for a given post — same
  /// keyword pool, but the OPPOSITE status (a "found" post looking for
  /// matching "missing" reports, and vice versa), which is the core
  /// match-making the app exists for.
  Future<List<ReportPost>> findPossibleMatches({
    required String excludePostId,
    required List<String> keywords,
    required PostStatus oppositeOf,
  }) async {
    if (keywords.isEmpty) return const [];

    try {
      // In Firestore, combining equality filters + arrayContainsAny + orderBy requires a composite index.
      // Limiting keywords to Firestore's arrayContainsAny max (10 items) and sorting in-memory
      // provides immediate match-making without requiring index deployment.
      final safeKeywords = keywords.take(10).toList();
      final snap = await _posts
          .where('audience', isEqualTo: 'public')
          .where('status', isEqualTo: oppositeOf.storageValue)
          .where('searchKeywords', arrayContainsAny: safeKeywords)
          .limit(20)
          .get();

      final matches = snap.docs
          .map(ReportPost.fromFirestore)
          .where((p) => p.id != excludePostId)
          .toList();

      matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return matches.take(10).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ReportPost?> fetchById(String id) async {
    final snap = await _posts.doc(id).get();
    if (!snap.exists) return null;
    return ReportPost.fromFirestore(snap);
  }

  /// Atomic like/unlike — safe even if two devices toggle at once,
  /// unlike the old implementation which kept `_likesCount` as
  /// throwaway local widget state that reset on every rebuild.
  Future<void> setLiked({required String postId, required String uid, required bool liked}) {
    return _posts.doc(postId).update({
      'likedBy': liked ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    });
  }

  /// Saved reports are private per user. Storing only the post id avoids
  /// stale duplicated report content and keeps a save lightweight.
  Stream<List<String>> watchSavedPostIds(String uid) {
    return _savedPosts(uid)
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toList());
  }

  Future<void> setSaved({required String uid, required String postId, required bool saved}) {
    final ref = _savedPosts(uid).doc(postId);
    return saved
        ? ref.set({'postId': postId, 'savedAt': FieldValue.serverTimestamp()})
        : ref.delete();
  }
}
