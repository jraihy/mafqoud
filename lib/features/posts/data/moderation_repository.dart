import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/report_issue.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';

class ModerationRepository {
  ModerationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('reports');

  CollectionReference<Map<String, dynamic>> _blockedUsers(String uid) =>
      _firestore.collection('users').doc(uid).collection('blockedUsers');

  Future<void> submitReport({
    required String reporterUid,
    required ReportTargetType targetType,
    required String targetId,
    required String reason,
    String details = '',
  }) async {
    final report = ReportIssue(
      id: '',
      reporterUid: reporterUid,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      details: details,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    await _reports.add(report.toFirestore());
  }

  Future<void> blockUser({
    required String myUid,
    required String targetUid,
  }) async {
    if (myUid == targetUid) return;
    await _blockedUsers(myUid).doc(targetUid).set({
      'blockedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unblockUser({
    required String myUid,
    required String targetUid,
  }) async {
    await _blockedUsers(myUid).doc(targetUid).delete();
  }

  Stream<Set<String>> watchBlockedUserIds(String myUid) {
    return _blockedUsers(myUid).snapshots().map(
          (snap) => snap.docs.map((d) => d.id).toSet(),
        );
  }
}

final moderationRepositoryProvider = Provider<ModerationRepository>((ref) {
  return ModerationRepository();
});

final blockedUserIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(firebaseUserStreamProvider).value?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(moderationRepositoryProvider).watchBlockedUserIds(uid);
});
