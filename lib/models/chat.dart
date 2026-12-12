class Conversation {
  final String conversationId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String lastMessage;
  final String lastMessageTime;
  final int unreadCount;

  Conversation({
    required this.conversationId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.unreadCount,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      conversationId: json['conversation_id']?.toString() ?? '',
      otherUserId: json['other_user_id']?.toString() ?? '',
      otherUserName: json['other_user_name']?.toString() ?? '',
      otherUserAvatar: json['other_user_avatar']?.toString(),
      lastMessage: json['last_message']?.toString() ?? '',
      lastMessageTime: json['last_message_time']?.toString() ?? '',
      unreadCount: json['unread_count'] is int ? json['unread_count'] : int.tryParse(json['unread_count']?.toString() ?? '0') ?? 0,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String content;
  final String timestamp;
  final List<String> attachments;
  final bool isDeleted;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.content,
    required this.timestamp,
    this.attachments = const [],
    this.isDeleted = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    List<String> attachmentList = [];
    if (json['attachments'] != null) {
      attachmentList = (json['attachments'] as List)
          .map((a) => a?.toString() ?? '')
          .where((a) => a.isNotEmpty)
          .toList();
    }
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      timestamp: json['timestamp']?.toString() ?? json['created_at']?.toString() ?? '',
      attachments: attachmentList,
      isDeleted: json['is_deleted'] == true,
    );
  }
}

class Contact {
  final String userId;
  final String fullName;
  final String role;
  final String? avatar;
  final String? department;
  final String? grade;
  final String? section;

  Contact({
    required this.userId,
    required this.fullName,
    required this.role,
    this.avatar,
    this.department,
    this.grade,
    this.section,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      userId: json['user_id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      avatar: json['avatar']?.toString(),
      department: json['department']?.toString(),
      grade: json['grade']?.toString(),
      section: json['section']?.toString(),
    );
  }
}
