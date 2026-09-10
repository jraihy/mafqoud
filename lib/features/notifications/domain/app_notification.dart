import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.data = const {},
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime? createdAt;
  final bool isRead;
  final Map<String, dynamic> data;

  factory AppNotification.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    final timestamp = d['createdAt'];
    return AppNotification(
      id: doc.id,
      type: d['type']?.toString() ?? 'system',
      title: d['title']?.toString() ?? '',
      body: d['body']?.toString() ?? '',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
      isRead: d['readAt'] is Timestamp,
      data: d['data'] is Map ? Map<String, dynamic>.from(d['data'] as Map) : const {},
    );
  }
}
