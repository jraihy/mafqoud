import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mafqud/features/posts/domain/post_comment.dart';

class CommentsRepository {
  CommentsRepository({FirebaseFirestore? firestore}) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _comments(String postId) =>
      _firestore.collection('posts').doc(postId).collection('comments');

  Stream<List<PostComment>> watchComments(String postId) {
    return _comments(postId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PostComment.fromFirestore).toList());
  }

  /// Adds the comment AND increments the parent post's `commentsCount`
  /// atomically in a single transaction, so the denormalized counter
  /// shown on post cards can never drift from the real subcollection
  /// count even under concurrent writes from multiple users.
  Future<void> addComment(String postId, PostComment comment) async {
    final postRef = _firestore.collection('posts').doc(postId);
    final commentRef = _comments(postId).doc();

    await _firestore.runTransaction((transaction) async {
      final postSnap = await transaction.get(postRef);
      final currentCount = (postSnap.data()?['commentsCount'] as num?)?.toInt() ?? 0;
      transaction.set(commentRef, comment.toFirestore());
      transaction.update(postRef, {'commentsCount': currentCount + 1});
    });
  }

  Future<void> togglePin({
    required String postId,
    required String commentId,
    required bool isPinned,
  }) {
    return _comments(postId).doc(commentId).update({'isPinned': isPinned});
  }
}
