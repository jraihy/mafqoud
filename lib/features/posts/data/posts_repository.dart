import 'dart:async';

import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/utils/search_keywords.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class ReportStats {
  const ReportStats({
    required this.total,
    required this.activeMissing,
    required this.activeFound,
    required this.resolved,
  });

  final int total;
  final int activeMissing;
  final int activeFound;
  final int resolved;

  factory ReportStats.fromMap(Map<String, dynamic> map) {
    int readInt(List<String> keys) {
      for (final key in keys) {
        final value = map[key];
        if (value is num) return value.toInt();
        if (value is String) {
          final parsed = int.tryParse(value);
          if (parsed != null) return parsed;
        }
      }
      return 0;
    }

    return ReportStats(
      total: readInt(const ['total_count', 'total', 'total_reports']),
      activeMissing: readInt(const [
        'active_missing_count',
        'active_missing',
        'missing',
        'missing_count',
      ]),
      activeFound: readInt(const [
        'active_found_count',
        'active_found',
        'found',
        'found_count',
      ]),
      resolved: readInt(const ['resolved_count', 'resolved', 'closed']),
    );
  }
}

class PostsRepository {
  PostsRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Stream<List<ReportPost>> watchPublicFeed({
    PostStatus? status,
    PostCategory? category,
  }) {
    var query = _client
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('audience', 'public');
    if (status != null) query = query.eq('status', status.storageValue);
    if (category != null) query = query.eq('category', category.storageValue);
    return query
        .order('created_at', ascending: false)
        .limit(50)
        .map((rows) => rows.map(ReportPost.fromRow).toList());
  }

  Stream<List<ReportPost>> watchHomeFeed(Set<String> joinedCommunityIds) {
    late final StreamController<List<ReportPost>> controller;
    final publicPosts = <String, ReportPost>{};
    final communityPosts = <String, ReportPost>{};
    final subscriptions = <StreamSubscription<dynamic>>[];

    void emit() {
      if (controller.isClosed) return;
      final merged = <String, ReportPost>{
        ...publicPosts,
        ...communityPosts,
      }.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!controller.isClosed) {
        controller.add(merged);
      }
    }

    void handleError(Object error, StackTrace stackTrace) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<List<ReportPost>>(
      onListen: () {
        subscriptions.add(
          watchPublicFeed().listen((posts) {
            publicPosts
              ..clear()
              ..addEntries(posts.map((post) => MapEntry(post.id, post)));
            emit();
          }, onError: handleError),
        );

        final ids = joinedCommunityIds.toList();
        for (var i = 0; i < ids.length; i += 100) {
          final chunk = ids.skip(i).take(100).toList();
          final subscription = _client
              .from('posts')
              .stream(primaryKey: ['id'])
              .inFilter('community_id', chunk)
              .order('created_at', ascending: false)
              .limit(50)
              .listen((rows) {
                communityPosts.removeWhere(
                  (_, post) => chunk.contains(post.communityId),
                );
                for (final post in rows.map(ReportPost.fromRow)) {
                  if (post.audience == PostAudience.community) {
                    communityPosts[post.id] = post;
                  }
                }
                emit();
              }, onError: handleError);
          subscriptions.add(subscription);
        }
      },
      onCancel: () async {
        await Future.wait(
          subscriptions.map((subscription) => subscription.cancel()),
        );
        subscriptions.clear();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream.asyncMap(_withAuthorPhotos);
  }

  Stream<List<ReportPost>> watchForCommunity(String communityId) {
    return _client
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('community_id', communityId)
        .order('created_at', ascending: false)
        .limit(50)
        .map((rows) => rows.map(ReportPost.fromRow).toList())
        .asyncMap(_withAuthorPhotos);
  }

  Stream<List<ReportPost>> watchOwnedBy(String uid) {
    return _client
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('owner_uid', uid)
        .order('created_at', ascending: false)
        .limit(50)
        .map((rows) => rows.map(ReportPost.fromRow).toList())
        .asyncMap(_withAuthorPhotos);
  }

  Future<String> createPost(ReportPost post) async {
    await createPostWithId(post);
    return post.id;
  }

  String newPostId() => const Uuid().v4();

  Future<void> createPostWithId(ReportPost post) async {
    await _client.from('posts').insert(post.toRow());
  }

  Future<void> updatePost(ReportPost post) async {
    final update = post.toRow()
      ..remove('id')
      ..remove('owner_uid');
    await _client.from('posts').update(update).eq('id', post.id);
  }

  Future<void> deletePost(String id) async {
    await _client.from('posts').delete().eq('id', id);
  }

  Future<void> updateResolution({
    required String postId,
    required PostResolution resolution,
    String? closingReason,
  }) async {
    final payload = <String, dynamic>{
      'resolution': resolution.storageValue,
      'resolved_at': resolution.isClosed
          ? DateTime.now().toUtc().toIso8601String()
          : null,
    };
    if (resolution == PostResolution.open) {
      payload['closing_reason'] = '';
    } else if (closingReason != null) {
      payload['closing_reason'] = closingReason;
    }
    await _client.from('posts').update(payload).eq('id', postId);
  }

  Stream<ReportPost?> watchById(String id) {
    return _client
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('id', id)
        .limit(1)
        .map((rows) => rows.isEmpty ? null : ReportPost.fromRow(rows.first))
        .asyncMap((post) async {
          if (post == null) return null;
          return (await _withAuthorPhotos([post])).first;
        });
  }

  Future<List<ReportPost>> searchPublic({
    required List<String> keywords,
    PostStatus? status,
    PostCategory? category,
  }) async {
    if (keywords.isEmpty) return const [];
    var query = _client
        .from('posts')
        .select()
        .eq('audience', 'public')
        .overlaps('search_keywords', keywords);
    if (status != null) query = query.eq('status', status.storageValue);
    if (category != null) query = query.eq('category', category.storageValue);
    final rows = await query.order('created_at', ascending: false).limit(40);
    return _withAuthorPhotos(rows.map(ReportPost.fromRow).toList());
  }

  Future<List<ReportPost>> findPossibleMatches({
    required String excludePostId,
    required List<String> keywords,
    required PostStatus oppositeOf,
  }) async {
    if (keywords.isEmpty) return const [];
    final rows = await _client
        .from('posts')
        .select()
        .eq('audience', 'public')
        .eq('status', oppositeOf.storageValue)
        .neq('id', excludePostId)
        .overlaps('search_keywords', keywords.take(100).toList())
        .order('created_at', ascending: false)
        .limit(40);

    final matches = rows
        .map(ReportPost.fromRow)
        .where((post) => !post.resolution.isClosed)
        .toList();
    int score(ReportPost post) => SearchKeywords.forPost(
      title: post.title,
      body: post.body,
      location: post.location,
      category: post.category,
      status: post.status,
    ).toSet().intersection(keywords.toSet()).length;
    matches.sort((a, b) => score(b).compareTo(score(a)));
    return _withAuthorPhotos(matches.take(10).toList());
  }

  Future<List<ReportPost>> fetchPublicFeedPage({
    DateTime? before,
    int limit = 25,
  }) async {
    var query = _client.from('posts').select().eq('audience', 'public');
    if (before != null) {
      query = query.lt('created_at', before.toUtc().toIso8601String());
    }
    final rows = await query
        .order('created_at', ascending: false)
        .limit(limit);
    return _withAuthorPhotos(rows.map(ReportPost.fromRow).toList());
  }

  Future<ReportStats?> fetchPublicReportStats() async {
    try {
      final res = await _client.rpc('get_public_report_stats');
      return _parseReportStats(res);
    } catch (_) {
      return null;
    }
  }

  Future<ReportStats?> fetchCommunityReportStats(String communityId) async {
    try {
      final res = await _client.rpc(
        'get_community_report_stats',
        params: {'p_community_id': communityId},
      );
      return _parseReportStats(res);
    } catch (_) {
      return null;
    }
  }

  ReportStats? _parseReportStats(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      return ReportStats.fromMap(Map<String, dynamic>.from(raw));
    }
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return ReportStats.fromMap(Map<String, dynamic>.from(raw.first as Map));
    }
    return null;
  }

  Future<ReportPost?> fetchById(String id) async {
    final row = await _client.from('posts').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return (await _withAuthorPhotos([ReportPost.fromRow(row)])).first;
  }

  /// Batched lookup for multiple post IDs, preserving the caller's order.
  Future<List<ReportPost>> fetchByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final uniqueIds = ids.toSet().toList();
    final byId = <String, ReportPost>{};
    for (var i = 0; i < uniqueIds.length; i += 100) {
      final chunk = uniqueIds.skip(i).take(100).toList();
      final rows = await _client.from('posts').select().inFilter('id', chunk);
      for (final post in rows.map(ReportPost.fromRow)) {
        byId[post.id] = post;
      }
    }
    return _withAuthorPhotos([
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ]);
  }

  Future<List<ReportPost>> _withAuthorPhotos(List<ReportPost> posts) async {
    if (posts.isEmpty || _client.auth.currentUser == null) return posts;

    try {
      final photoUrlsByPostId = <String, String?>{};
      for (var start = 0; start < posts.length; start += 100) {
        final chunk = posts.skip(start).take(100).toList();
        final rows = await _client.rpc(
          'get_visible_post_author_photos',
          params: {'p_post_ids': chunk.map((post) => post.id).toList()},
        );
        for (final row in rows as List) {
          final photo = Map<String, dynamic>.from(row as Map);
          final postId = photo['post_id'] as String?;
          if (postId != null) {
            photoUrlsByPostId[postId] = photo['photo_url'] as String?;
          }
        }
      }

      return posts
          .map(
            (post) => post.copyWith(authorPhotoUrl: photoUrlsByPostId[post.id]),
          )
          .toList();
    } catch (_) {
      return posts;
    }
  }

  Future<void> setLiked({
    required String postId,
    required String uid,
    required bool liked,
  }) async {
    if (_client.auth.currentUser?.id != uid) {
      throw StateError('Cannot change a like for another user.');
    }
    await _client.rpc(
      'set_post_liked',
      params: {'p_post_id': postId, 'p_liked': liked},
    );
  }

  Stream<List<String>> watchSavedPostIds(String uid) {
    return _client
        .from('saved_posts')
        .stream(primaryKey: ['uid', 'post_id'])
        .eq('uid', uid)
        .order('saved_at', ascending: false)
        .limit(50)
        .map(
          (rows) => rows
              .map((row) => row['post_id']?.toString())
              .whereType<String>()
              .toList(),
        );
  }

  Future<void> setSaved({
    required String uid,
    required String postId,
    required bool saved,
  }) async {
    if (_client.auth.currentUser?.id != uid) {
      throw StateError('Cannot change saved posts for another user.');
    }
    final query = _client.from('saved_posts');
    if (saved) {
      await query.upsert({'uid': uid, 'post_id': postId});
    } else {
      await query.delete().eq('uid', uid).eq('post_id', postId);
    }
  }
}
