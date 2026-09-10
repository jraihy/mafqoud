import 'package:cloud_firestore/cloud_firestore.dart';

class PostComment {
  const PostComment({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.isClue = false,
    this.isPinned = false,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime createdAt;
  final bool isClue;
  final bool isPinned;

  factory PostComment.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final timestamp = data['createdAt'];
    return PostComment(
      id: doc.id,
      authorUid: (data['authorUid'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
      isClue: (data['isClue'] as bool?) ?? false,
      isPinned: (data['isPinned'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'authorUid': authorUid,
      'authorName': authorName,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'isClue': isClue,
      'isPinned': isPinned,
    };
  }
}
