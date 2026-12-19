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

    final conversations = _client.from('chat_conversations');
    try {
      final existing = await conversations
          .select()
          .eq('post_id', postId)
          .eq('participant_one_uid', p1)
          .eq('participant_two_uid', p2)
          .maybeSingle();
      if (existing != null) return ChatConversation.fromRow(existing);

      final created = await conversations
          .insert({
            'post_id': postId,
            'participant_one_uid': p1,
            'participant_two_uid': p2,
          })
          .select()
          .single();
      return ChatConversation.fromRow(created);
    } catch (e) {
      // Two users can open the same post at once. If the unique key won the
      // race for the other request, return the conversation they created.
      if (e is PostgrestException && e.code == '23505') {
        try {
          final existing = await conversations
              .select()
              .eq('post_id', postId)
              .eq('participant_one_uid', p1)
              .eq('participant_two_uid', p2)
              .maybeSingle();
          if (existing != null) return ChatConversation.fromRow(existing);
        } catch (lookupError) {
          debugPrint('ChatRepository conversation lookup error: $lookupError');
        }
      }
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
