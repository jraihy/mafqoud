import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';

class CommunitiesRepository {
  CommunitiesRepository({FirebaseFirestore? firestore}) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _communities => _firestore.collection('communities');
  CollectionReference<Map<String, dynamic>> _members(String communityId) => _communities.doc(communityId).collection('members');

  Stream<List<Community>> watchAll() {
    return _communities.orderBy('createdAt', descending: true).snapshots().map(
      (snap) => snap.docs.map(Community.fromFirestore).toList(),
    );
  }

  Stream<Community?> watchById(String id) {
    return _communities.doc(id).snapshots().map((doc) => doc.exists ? Community.fromFirestore(doc) : null);
  }

  /// Every community a given uid has joined, across the whole
  /// collection — a `collectionGroup` query on the `members`
  /// subcollections (see `firestore.indexes.json` for the required
  /// collection-group index on `uid`).
  Stream<Set<String>> watchJoinedCommunityIds(String uid) {
    return _firestore
        .collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.reference.parent.parent!.id).toSet());
  }

  Stream<List<CommunityMember>> watchMembers(String communityId) {
    return _members(communityId).orderBy('joinedAt').snapshots().map(
      (snap) => snap.docs.map(CommunityMember.fromFirestore).toList(),
    );
  }

  String newCommunityId() => _communities.doc().id;

  /// One-shot (non-realtime) member fetch — used by the "select
  /// recipients" picker in post creation, which only needs a snapshot
  /// at the moment the sheet opens rather than a live subscription.
  Future<List<CommunityMember>> fetchMembersOnce(String communityId) async {
    final snap = await _members(communityId).get();
    return snap.docs.map(CommunityMember.fromFirestore).toList();
  }

  Future<void> create(Community community) {
    return _communities.doc(community.id).set(community.toFirestore());
  }

  Future<void> delete(String communityId) {
    return _communities.doc(communityId).delete();
  }

  Future<void> updateImage(String communityId, String imageUrl) {
    return _communities.doc(communityId).update({'imageUrl': imageUrl});
  }

  /// Adds the member doc AND increments `memberCount` atomically, so
  /// the counter shown across the app can't drift from the real
  /// member subcollection under concurrent joins.
  Future<void> join(String communityId, CommunityMember member) async {
    final communityRef = _communities.doc(communityId);
    final memberRef = _members(communityId).doc(member.uid);

    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(communityRef);
      final current = (snap.data()?['memberCount'] as num?)?.toInt() ?? 0;
      transaction.set(memberRef, member.toFirestore());
      transaction.update(communityRef, {'memberCount': current + 1});
    });
  }

  Future<void> leave(String communityId, String uid) async {
    final communityRef = _communities.doc(communityId);
    final memberRef = _members(communityId).doc(uid);

    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(communityRef);
      final current = (snap.data()?['memberCount'] as num?)?.toInt() ?? 0;
      transaction.delete(memberRef);
      transaction.update(communityRef, {
        'memberCount': current > 0 ? current - 1 : 0,
        // Leaving also revokes admin status — an admin who leaves
        // shouldn't silently keep admin rights on a community they're
        // no longer part of.
        'adminUids': FieldValue.arrayRemove([uid]),
      });
    });
  }

  Future<void> promoteToAdmin(String communityId, String uid) {
    return _communities.doc(communityId).update({
      'adminUids': FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> demoteAdmin(String communityId, String uid) {
    return _communities.doc(communityId).update({
      'adminUids': FieldValue.arrayRemove([uid]),
    });
  }

  Future<void> updateRules(String communityId, List<String> rules) {
    return _communities.doc(communityId).update({
      'rules': rules,
    });
  }

  Future<void> updateCommunity(
    String communityId, {
    String? name,
    String? description,
    List<String>? rules,
  }) {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (description != null) data['description'] = description;
    if (rules != null) data['rules'] = rules;
    return _communities.doc(communityId).update(data);
  }
}
