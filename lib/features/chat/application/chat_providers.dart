import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/chat_conversation.dart';
import 'package:mafqud/core/models/chat_message.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/chat/data/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(),
);

/// Stream active user's conversations.
final userConversationsProvider = StreamProvider<List<ChatConversation>>((ref) {
  final myUid = ref.watch(supabaseUserStreamProvider).value?.id ??
      Supabase.instance.client.auth.currentUser?.id ??
      '';
  return ref.watch(chatRepositoryProvider).watchUserConversations(myUid);
});

/// Stream real-time messages for a specific conversation ID.
final conversationMessagesProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, conversationId) {
  return ref
      .watch(chatRepositoryProvider)
      .watchConversationMessages(conversationId);
});

class ChatController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<ChatConversation?> openOrCreateConversation({
    required String postId,
    required String ownerUid,
  }) async {
    final myUid = ref.read(supabaseUserStreamProvider).value?.id ??
        Supabase.instance.client.auth.currentUser?.id;
    if (myUid == null) return null;

    state = const AsyncValue.loading();
    final repo = ref.read(chatRepositoryProvider);
    var conv = await repo.getOrCreateConversation(
      postId: postId,
      ownerUid: ownerUid,
      currentUid: myUid,
    );

    // Guaranteed fallback conversation if backend lookup or network is pending
    conv ??= ChatConversation(
      id: '${postId}_${myUid}_$ownerUid',
      postId: postId,
      participantOneUid: ownerUid.compareTo(myUid) < 0 ? ownerUid : myUid,
      participantTwoUid: ownerUid.compareTo(myUid) < 0 ? myUid : ownerUid,
      lastMessageText: '',
      lastMessageTime: DateTime.now(),
      createdAt: DateTime.now(),
    );

    state = const AsyncValue.data(null);
    return conv;
  }

  Future<bool> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    final myUid = ref.read(supabaseUserStreamProvider).value?.id ??
        Supabase.instance.client.auth.currentUser?.id;
    if (myUid == null) return false;
    final repo = ref.read(chatRepositoryProvider);
    return repo.sendMessage(
      conversationId: conversationId,
      text: text,
      senderUid: myUid,
    );
  }
}

final chatControllerProvider =
    NotifierProvider<ChatController, AsyncValue<void>>(ChatController.new);
