class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderRole,
    required this.text,
    required this.sentAt,
    this.seenAt,
  });

  factory ChatMessage.fromFirestore(String id, Map<String, dynamic> data) {
    return ChatMessage(
      id: id,
      senderUid: (data['senderUid'] as String?) ?? '',
      senderRole: (data['senderRole'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      sentAt: DateTime.tryParse((data['sentAt'] as String?) ?? '') ?? DateTime.now(),
      seenAt: data['seenAt'] == null ? null : DateTime.tryParse(data['seenAt'] as String),
    );
  }

  final String id;
  final String senderUid;
  final String senderRole;
  final String text;
  final DateTime sentAt;
  final DateTime? seenAt;

  bool get seen => seenAt != null;
}
