/// A denormalized snapshot of a member's identity within a community.
///
/// Deliberately a *copy* of the joining user's name/photo at join time,
/// not a live join against `profiles`, so members can be listed without
/// exposing account details.
class CommunityMember {
  const CommunityMember({
    required this.uid,
    required this.displayName,
    required this.joinedAt,
    this.photoUrl,
  });

  final String uid;
  final String displayName;
  final DateTime joinedAt;
  final String? photoUrl;

  factory CommunityMember.fromRow(Map<String, dynamic> data) {
    return CommunityMember(
      uid: data['uid'] as String,
      displayName: (data['display_name'] as String?)?.trim().isNotEmpty == true
          ? (data['display_name'] as String).trim()
          : 'Member',
      joinedAt: data['joined_at'] == null
          ? DateTime.now()
          : DateTime.parse(data['joined_at'] as String),
      photoUrl: data['photo_url'] as String?,
    );
  }

  Map<String, dynamic> toRow(String communityId) {
    return {
      'community_id': communityId,
      'uid': uid,
      'display_name': displayName,
      if (photoUrl != null) 'photo_url': photoUrl,
    };
  }
}
