import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mafqud/core/models/chat_conversation.dart';
import 'package:mafqud/core/models/chat_message.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatRepository {
  ChatRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Get existing conversation for post between two users, or create a new one.
  Future<ChatConversation?> getOrCreateConversation({
    required String postId,
    required String ownerUid,
    required String currentUid,
  }) async {
    if (postId.isEmpty || ownerUid.isEmpty || currentUid.isEmpty) return null;

    // Order participants deterministically to enforce uniqueness
    final p1 = ownerUid.compareTo(currentUid) < 0 ? ownerUid : currentUid;
    final p2 = ownerUid.compareTo(currentUid) < 0 ? currentUid : ownerUid;

    try {
      // The unique constraint makes this a single round-trip instead of a
      // SELECT followed by an INSERT. Only provide the conflict-key columns:
      // on an existing conversation this leaves its last-message fields intact.
      final conversation = await _client
          .from('chat_conversations')
          .upsert({
            'post_id': postId,
            'participant_one_uid': p1,
            'participant_two_uid': p2,
          }, onConflict: 'post_id,participant_one_uid,participant_two_uid')
          .select()
          .single();

      return ChatConversation.fromRow(conversation);
    } catch (e) {
      debugPrint('ChatRepository.getOrCreateConversation error: $e');
      return null;
    }
  }

  /// Stream active user's conversations list in real-time.
  Stream<List<ChatConversation>> watchUserConversations(String myUid) {
    if (myUid.isEmpty) return Stream.value(const []);
    return _client
        .from('chat_conversations')
        .stream(primaryKey: ['id'])
        .order('last_message_time', ascending: false)
        .map((rows) {
          return rows
              .map(ChatConversation.fromRow)
              .where((c) => c.participantOneUid == myUid || c.participantTwoUid == myUid)
              .toList();
        });
  }

  /// Stream messages for a specific conversation in real-time.
  Stream<List<ChatMessage>> watchConversationMessages(String conversationId) {
    if (conversationId.isEmpty) return Stream.value(const []);
    return _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromRow).toList());
  }

  /// Send a new message and update conversation's last_message_text.
  Future<bool> sendMessage({
    required String conversationId,
    required String text,
    required String senderUid,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || conversationId.isEmpty) return false;

    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _client.from('chat_messages').insert({
        'conversation_id': conversationId,
        'sender_uid': senderUid,
        'text': cleanText,
      });

      await _client.from('chat_conversations').update({
        'last_message_text': cleanText,
        'last_message_time': nowIso,
        'updated_at': nowIso,
      }).eq('id', conversationId);

      return true;
    } catch (e) {
      debugPrint('ChatRepository.sendMessage error: $e');
      return false;
    }
  }
}
