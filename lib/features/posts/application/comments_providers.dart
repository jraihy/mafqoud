import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/data/comments_repository.dart';
import 'package:mafqud/features/posts/domain/post_comment.dart';

final commentsRepositoryProvider = Provider<CommentsRepository>(
  (ref) => CommentsRepository(),
);

final commentsStreamProvider = StreamProvider.autoDispose
    .family<List<PostComment>, String>((ref, postId) {
      return ref.watch(commentsRepositoryProvider).watchComments(postId);
    });

class AddCommentController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> submit({
    required String postId,
    required String text,
    bool isClue = false,
  }) async {
    final authUser = ref.read(supabaseUserStreamProvider).value;
    final cleanText = text.trim();
    if (authUser == null || cleanText.isEmpty || cleanText.length > 2000) {
      return false;
    }

    state = const AsyncLoading();
    final profile = ref.read(currentUserProfileProvider).value;
    final photoUrl = profile?.photoUrl ?? authUser.photoUrl;

    final result = await AsyncValue.guard(() {
      return ref
          .read(commentsRepositoryProvider)
          .addComment(
            postId,
            PostComment(
              id: '',
              authorUid: authUser.id,
              authorName: authUser.fullName.isNotEmpty
                  ? authUser.fullName
                  : 'User',
              text: cleanText,
              createdAt: DateTime.now(),
              authorPhotoUrl: photoUrl,
              isClue: isClue,
            ),
          );
    });
    if (!ref.mounted) return false;
    state = result.hasError ? result : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> togglePin({
    required String postId,
    required String commentId,
    required bool isPinned,
  }) async {
    final result = await AsyncValue.guard(() {
      return ref
          .read(commentsRepositoryProvider)
          .togglePin(postId: postId, commentId: commentId, isPinned: isPinned);
    });
    if (!ref.mounted) return false;
    return !result.hasError;
  }
}

final addCommentControllerProvider =
    AsyncNotifierProvider<AddCommentController, void>(AddCommentController.new);
