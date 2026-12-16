class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderUid,
    required this.text,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String conversationId;
  final String senderUid;
  final String text;
  final DateTime createdAt;
  final bool isRead;

  bool isSentByMe(String myUid) => senderUid == myUid;

  factory ChatMessage.fromRow(Map<String, dynamic> data) {
    return ChatMessage(
      id: data['id']?.toString() ?? '',
      conversationId: data['conversation_id']?.toString() ?? '',
      senderUid: data['sender_uid']?.toString() ?? '',
      text: data['text']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      isRead: (data['is_read'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_uid': senderUid,
      'text': text,
      'is_read': isRead,
    };
  }
}
