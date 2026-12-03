import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/utils/search_keywords.dart';

/// A lost/found report persisted in Supabase's `posts` table.
///
/// Deliberately has NO `Color`/`IconData` getters — those are a
/// presentation concern and belong in `post_visuals.dart`, resolved
/// against the *active* [AppColorTokens] so a post's color always
/// matches the current theme instead of a hardcoded palette baked
/// into the model.
class ReportPost {
  const ReportPost({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.body,
    required this.category,
    required this.status,
    required this.location,
    required this.imageUrls,
    required this.createdAt,
    this.phone = '',
    this.reporterName = '',
    this.authorPhotoUrl,
    this.likedBy = const <String>[],
    this.commentsCount = 0,
    this.communityId,
    this.audience = PostAudience.public,
    this.recipientUserIds = const <String>[],
    this.geoPoint,
    this.resolution = PostResolution.open,
    this.resolvedAt,
    this.isAuthorVerified = false,
    this.commentsOnly = false,
    this.viewsCount = 0,
    this.closingReason = '',
  });

  final String id;
  final String ownerUid;
  final String title;
  final String body;
  final PostCategory category;
  final PostStatus status;
  final String location;
  final List<String> imageUrls;
  final DateTime createdAt;
  final String phone;
  final String reporterName;
  final String? authorPhotoUrl;
  final List<String> likedBy;
  final int commentsCount;
  final String? communityId;
  final PostAudience audience;
  final List<String> recipientUserIds;
  final GeoPoint? geoPoint;
  final PostResolution resolution;
  final DateTime? resolvedAt;
  final bool isAuthorVerified;
  final bool commentsOnly;
  final int viewsCount;
  final String closingReason;

  String get imageUrl => imageUrls.isNotEmpty ? imageUrls.first : '';
  int get likesCount => likedBy.length;
  bool likedByUser(String? uid) => uid != null && likedBy.contains(uid);
  bool get isMissing => status == PostStatus.missing;

  factory ReportPost.fromRow(Map<String, dynamic> data) {
    final latitude = data['latitude'] as num?;
    final longitude = data['longitude'] as num?;
    return ReportPost(
      id: data['id']?.toString() ?? '',
      ownerUid: data['owner_uid']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      category: PostCategory.fromStorage(data['category']?.toString()),
      status: PostStatus.fromStorage(data['status']?.toString()),
      location: data['location']?.toString() ?? '',
      imageUrls:
          (data['image_urls'] as List?)?.whereType<String>().toList() ??
          const [],
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      phone: data['phone']?.toString() ?? '',
      reporterName: data['reporter_name']?.toString() ?? '',
      likedBy:
          (data['liked_by'] as List?)?.whereType<String>().toList() ?? const [],
      commentsCount: (data['comments_count'] as num?)?.toInt() ?? 0,
      communityId: data['community_id']?.toString(),
      audience: PostAudience.fromStorage(data['audience']?.toString()),
      recipientUserIds:
          (data['recipient_user_ids'] as List?)?.whereType<String>().toList() ??
          const [],
      geoPoint: latitude != null && longitude != null
          ? GeoPoint(latitude.toDouble(), longitude.toDouble())
          : null,
      resolution: PostResolution.fromStorage(data['resolution']?.toString()),
      resolvedAt: data['resolved_at'] == null
          ? null
          : DateTime.tryParse(data['resolved_at']?.toString() ?? ''),
      isAuthorVerified: (data['is_author_verified'] as bool?) ?? false,
      commentsOnly: (data['comments_only'] as bool?) ?? false,
      viewsCount: (data['views_count'] as num?)?.toInt() ?? 0,
      closingReason: data['closing_reason']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'owner_uid': ownerUid,
      'title': title,
      'body': body,
      'category': category.storageValue,
      'status': status.storageValue,
      'location': location,
      'image_urls': imageUrls,
      'phone': phone,
      'reporter_name': reporterName,
      'community_id': communityId,
      'audience': audience.storageValue,
      'recipient_user_ids': recipientUserIds,
      'latitude': geoPoint?.latitude,
      'longitude': geoPoint?.longitude,
      'resolution': resolution.storageValue,
      'resolved_at': resolvedAt?.toUtc().toIso8601String(),
      'comments_only': commentsOnly,
      'closing_reason': closingReason,
      'search_keywords': SearchKeywords.forPost(
        title: title,
        body: body,
        location: location,
        category: category,
        status: status,
      ),
    };
  }

  ReportPost copyWith({
    String? title,
    String? body,
    PostCategory? category,
    PostStatus? status,
    String? location,
    List<String>? imageUrls,
    String? phone,
    String? communityId,
    PostAudience? audience,
    List<String>? recipientUserIds,
    GeoPoint? geoPoint,
    PostResolution? resolution,
    DateTime? resolvedAt,
    bool? isAuthorVerified,
    bool? commentsOnly,
    int? viewsCount,
    String? closingReason,
    String? authorPhotoUrl,
  }) {
    return ReportPost(
      id: id,
      ownerUid: ownerUid,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      status: status ?? this.status,
      location: location ?? this.location,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt,
      phone: phone ?? this.phone,
      reporterName: reporterName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      likedBy: likedBy,
      commentsCount: commentsCount,
      communityId: communityId ?? this.communityId,
      audience: audience ?? this.audience,
      recipientUserIds: recipientUserIds ?? this.recipientUserIds,
      geoPoint: geoPoint ?? this.geoPoint,
      resolution: resolution ?? this.resolution,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      isAuthorVerified: isAuthorVerified ?? this.isAuthorVerified,
      commentsOnly: commentsOnly ?? this.commentsOnly,
      viewsCount: viewsCount ?? this.viewsCount,
      closingReason: closingReason ?? this.closingReason,
    );
  }
}

enum PostResolution {
  open,
  underReview,
  found,
  delivered,
  resolved,
  closed;

  String get storageValue => name;

  String label(bool isArabic) => switch (this) {
    PostResolution.open => isArabic ? 'منشور نشط' : 'Active report',
    PostResolution.underReview => isArabic ? 'قيد المراجعة' : 'Under review',
    PostResolution.found => isArabic ? 'تم العثور عليه' : 'Found',
    PostResolution.delivered => isArabic ? 'تم التسليم' : 'Delivered',
    PostResolution.resolved => isArabic ? 'تمت استعادته' : 'Resolved',
    PostResolution.closed => isArabic ? 'مغلق' : 'Closed',
  };

  bool get isClosed =>
      this == PostResolution.closed ||
      this == PostResolution.resolved ||
      this == PostResolution.delivered;

  static PostResolution fromStorage(String? value) {
    return PostResolution.values.firstWhere(
      (resolution) => resolution.name == value,
      orElse: () => PostResolution.open,
    );
  }
}

enum PostAudience {
  public,
  community,
  specific;

  String get storageValue => name;

  static PostAudience fromStorage(String? value) {
    return PostAudience.values.firstWhere(
      (a) => a.name == value,
      orElse: () => PostAudience.public,
    );
  }
}
