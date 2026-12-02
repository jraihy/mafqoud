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

  factory PostComment.fromRow(Map<String, dynamic> data) {
    return PostComment(
      id: data['id'] as String,
      authorUid: (data['author_uid'] as String?) ?? '',
      authorName: (data['author_name'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      createdAt: data['created_at'] == null
          ? DateTime.now()
          : DateTime.parse(data['created_at'] as String),
      isClue: (data['is_clue'] as bool?) ?? false,
      isPinned: (data['is_pinned'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toRow({required String postId}) {
    return {
      'post_id': postId,
      'author_uid': authorUid,
      'author_name': authorName,
      'text': text,
      'is_clue': isClue,
    };
  }
}
