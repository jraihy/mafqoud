import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mafqud/features/notifications/domain/app_notification.dart';

class NotificationsRepository {
  NotificationsRepository({FirebaseFirestore? firestore}) : _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _firestore;

  Stream<List<AppNotification>> watchForUser(String uid) {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(AppNotification.fromFirestore).toList());
  }

  Future<void> markRead(String id) => _firestore.collection('notifications').doc(id).update({'readAt': FieldValue.serverTimestamp()});

  Future<void> markAllRead(String uid) async {
    final snap = await _firestore.collection('notifications').where('recipientId', isEqualTo: uid).where('readAt', isNull: true).limit(400).get();
    if (snap.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'readAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
  }
}
