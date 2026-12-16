class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.postId,
    required this.participantOneUid,
    required this.participantTwoUid,
    required this.lastMessageText,
    required this.lastMessageTime,
    required this.createdAt,
    this.postTitle,
  });

  final String id;
  final String postId;
  final String participantOneUid;
  final String participantTwoUid;
  final String lastMessageText;
  final DateTime lastMessageTime;
  final DateTime createdAt;
  final String? postTitle;

  String getOtherUid(String myUid) {
    return participantOneUid == myUid ? participantTwoUid : participantOneUid;
  }

  factory ChatConversation.fromRow(Map<String, dynamic> data) {
    return ChatConversation(
      id: data['id']?.toString() ?? '',
      postId: data['post_id']?.toString() ?? '',
      participantOneUid: data['participant_one_uid']?.toString() ?? '',
      participantTwoUid: data['participant_two_uid']?.toString() ?? '',
      lastMessageText: data['last_message_text']?.toString() ?? '',
      lastMessageTime:
          DateTime.tryParse(data['last_message_time']?.toString() ?? '') ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      postTitle: data['post_title']?.toString(),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'post_id': postId,
      'participant_one_uid': participantOneUid,
      'participant_two_uid': participantTwoUid,
      'last_message_text': lastMessageText,
      'last_message_time': lastMessageTime.toUtc().toIso8601String(),
    };
  }
}
