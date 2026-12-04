import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight [SharedPreferences]-backed JSON cache storing the latest
/// 20 public [ReportPost] items for offline fallback on the home feed.
class PostsCacheStore {
  PostsCacheStore._();

  static final PostsCacheStore instance = PostsCacheStore._();

  static const String _kPublicPostsKey = 'cached_public_posts_v1';
  static const int _maxCachedPosts = 20;

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> savePublicPosts(List<ReportPost> posts) async {
    try {
      final prefs = await _getPrefs();
      final publicOnly = posts
          .where((post) => post.audience == PostAudience.public)
          .take(_maxCachedPosts)
          .map(_postToCacheMap)
          .toList(growable: false);
      await prefs.setString(_kPublicPostsKey, jsonEncode(publicOnly));
    } catch (e) {
      debugPrint('Failed to save public posts cache: $e');
    }
  }

  Future<List<ReportPost>> loadPublicPosts() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_kPublicPostsKey);
      if (raw == null || raw.isEmpty) return const <ReportPost>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <ReportPost>[];

      final result = <ReportPost>[];
      for (final item in decoded) {
        if (item is Map) {
          try {
            final map = Map<String, dynamic>.from(item);
            final post = ReportPost.fromRow(map).copyWith(
              authorPhotoUrl: map['author_photo_url'] as String?,
            );
            result.add(post);
          } catch (_) {
            // Skip malformed cached entries without failing the whole list.
          }
        }
      }
      return result;
    } catch (e) {
      debugPrint('Failed to load public posts cache: $e');
      return const <ReportPost>[];
    }
  }

  Map<String, dynamic> _postToCacheMap(ReportPost post) {
    return <String, dynamic>{
      'id': post.id,
      'owner_uid': post.ownerUid,
      'title': post.title,
      'body': post.body,
      'category': post.category.storageValue,
      'status': post.status.storageValue,
      'location': post.location,
      'image_urls': post.imageUrls,
      'created_at': post.createdAt.toUtc().toIso8601String(),
      'phone': post.phone,
      'reporter_name': post.reporterName,
      'author_photo_url': post.authorPhotoUrl,
      'liked_by': post.likedBy,
      'comments_count': post.commentsCount,
      'community_id': post.communityId,
      'audience': post.audience.storageValue,
      'recipient_user_ids': post.recipientUserIds,
      'latitude': post.geoPoint?.latitude,
      'longitude': post.geoPoint?.longitude,
      'resolution': post.resolution.storageValue,
      'resolved_at': post.resolvedAt?.toUtc().toIso8601String(),
      'is_author_verified': post.isAuthorVerified,
      'comments_only': post.commentsOnly,
      'views_count': post.viewsCount,
      'closing_reason': post.closingReason,
    };
  }
}
