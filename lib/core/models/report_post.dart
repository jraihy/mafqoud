import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/utils/search_keywords.dart';

/// A lost/found report. Persisted at `posts/{id}` in Firestore.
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

  factory ReportPost.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final timestamp = data['createdAt'];
    return ReportPost(
      id: doc.id,
      ownerUid: (data['ownerUid'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      category: PostCategory.fromStorage(data['category'] as String?),
      status: PostStatus.fromStorage(data['status'] as String?),
      location: (data['location'] as String?) ?? '',
      imageUrls: List<String>.from((data['imageUrls'] as List?) ?? const []),
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
      phone: (data['phone'] as String?) ?? '',
      reporterName: (data['reporterName'] as String?) ?? '',
      likedBy: List<String>.from((data['likedBy'] as List?) ?? const []),
      commentsCount: (data['commentsCount'] as num?)?.toInt() ?? 0,
      communityId: data['communityId'] as String?,
      audience: PostAudience.fromStorage(data['audience'] as String?),
      recipientUserIds: List<String>.from((data['recipientUserIds'] as List?) ?? const []),
      geoPoint: data['geoPoint'] as GeoPoint?,
      resolution: PostResolution.fromStorage(data['resolution'] as String?),
      resolvedAt: data['resolvedAt'] is Timestamp ? (data['resolvedAt'] as Timestamp).toDate() : null,
      isAuthorVerified: (data['isAuthorVerified'] as bool?) ?? false,
      commentsOnly: (data['commentsOnly'] as bool?) ?? false,
      viewsCount: (data['viewsCount'] as num?)?.toInt() ?? 0,
      closingReason: (data['closingReason'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerUid': ownerUid,
      'title': title,
      'body': body,
      'category': category.storageValue,
      'status': status.storageValue,
      'location': location,
      'imageUrls': imageUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'phone': phone,
      'reporterName': reporterName,
      'likedBy': likedBy,
      'commentsCount': commentsCount,
      if (communityId != null) 'communityId': communityId,
      'audience': audience.storageValue,
      'recipientUserIds': recipientUserIds,
      if (geoPoint != null) 'geoPoint': geoPoint,
      'resolution': resolution.storageValue,
      if (resolvedAt != null) 'resolvedAt': Timestamp.fromDate(resolvedAt!),
      'isAuthorVerified': isAuthorVerified,
      'commentsOnly': commentsOnly,
      'viewsCount': viewsCount,
      if (closingReason.isNotEmpty) 'closingReason': closingReason,
      'searchKeywords': SearchKeywords.forPost(title: title, body: body, location: location, category: category, status: status),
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

  bool get isClosed => this == PostResolution.closed || this == PostResolution.resolved || this == PostResolution.delivered;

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
    return PostAudience.values.firstWhere((a) => a.name == value, orElse: () => PostAudience.public);
  }
}
