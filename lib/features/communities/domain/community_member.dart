import 'package:cloud_firestore/cloud_firestore.dart';

/// Lives at `communities/{communityId}/members/{uid}`.
///
/// Deliberately a *copy* of the joining user's name/photo at join time,
/// not a live join against `users/{uid}` — because Phase 1's
/// `firestore.rules` only lets a user read their own `users/{uid}` doc.
/// Denormalizing here means the member list / admin picker can show
/// names without needing broader read access to everyone's profiles.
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

  factory CommunityMember.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final timestamp = data['joinedAt'];
    return CommunityMember(
      uid: doc.id,
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? (data['displayName'] as String).trim()
          : 'Member',
      joinedAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
      photoUrl: data['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid, // duplicated as a field (not just the doc id) so collectionGroup queries can filter on it
      'displayName': displayName,
      'joinedAt': Timestamp.fromDate(joinedAt),
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }
}
