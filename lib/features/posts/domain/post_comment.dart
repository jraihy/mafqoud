class PostComment {
  const PostComment({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorPhotoUrl,
    this.isClue = false,
    this.isPinned = false,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime createdAt;
  final String? authorPhotoUrl;
  final bool isClue;
  final bool isPinned;

  factory PostComment.fromRow(Map<String, dynamic> data) {
    return PostComment(
      id: data['id']?.toString() ?? '',
      authorUid: data['author_uid']?.toString() ?? '',
      authorName: data['author_name']?.toString() ?? '',
      text: data['text']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      authorPhotoUrl:
          data['author_photo_url']?.toString() ?? data['photo_url']?.toString(),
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
      'author_photo_url': authorPhotoUrl,
    };
  }
}
