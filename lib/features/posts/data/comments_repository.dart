import 'package:mafqud/features/posts/domain/post_comment.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommentsRepository {
  CommentsRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Stream<List<PostComment>> watchComments(String postId) {
    return _client
        .from('comments')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .order('created_at', ascending: false)
        .limit(100)
        .map((rows) => rows.map(PostComment.fromRow).toList());
  }

  Future<void> addComment(String postId, PostComment comment) async {
    await _client.from('comments').insert(comment.toRow(postId: postId));
  }

  Future<void> togglePin({
    required String postId,
    required String commentId,
    required bool isPinned,
  }) async {
    await _client
        .from('comments')
        .update({'is_pinned': isPinned})
        .eq('post_id', postId)
        .eq('id', commentId);
  }
}
