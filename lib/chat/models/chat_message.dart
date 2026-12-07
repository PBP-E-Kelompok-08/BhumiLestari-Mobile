import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Pesan individual dalam sesi obrolan AI atau direct chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderType,
    required this.content,
    this.senderEmail,
    this.senderName = '',
    this.isInheritedFromAi = false,
    this.isRead = false,
    this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: ChatJson.asString(json['id']),
      senderType: ChatJson.asString(json['sender_type'], fallback: 'system'),
      senderEmail: ChatJson.asNullableString(json['sender_email']),
      senderName: ChatJson.asString(json['sender_name']),
      content: ChatJson.asString(json['content']),
      isInheritedFromAi: ChatJson.asBool(json['is_inherited_from_ai']),
      isRead: ChatJson.asBool(json['is_read']),
      createdAt: ChatJson.asDateTime(json['created_at']),
    );
  }

  final String id;
  final String senderType;
  final String? senderEmail;
  final String senderName;
  final String content;
  final bool isInheritedFromAi;
  final bool isRead;
  final DateTime? createdAt;

  bool get isBuyer => senderType == 'buyer';
  bool get isSeller => senderType == 'seller';
  bool get isAi => senderType == 'ai';
  bool get isSystem => senderType == 'system';
}

/// Respons endpoint `POST /api/v1/chat/sessions/<id>/send/` termasuk auto-handover & jam tutup.
class ChatAiSendResult {
  const ChatAiSendResult({
    required this.handover,
    required this.reply,
    this.isClosed = false,
    this.messageId,
    this.sessionId,
    this.directSessionId,
    this.noticeMessage,
  });

  factory ChatAiSendResult.fromJson(Map<String, dynamic> json) {
    return ChatAiSendResult(
      handover: ChatJson.asBool(json['handover']),
      reply: ChatJson.asString(json['reply']),
      isClosed: ChatJson.asBool(json['is_closed']),
      messageId: ChatJson.asNullableString(json['message_id']),
      sessionId: ChatJson.asNullableString(json['session_id']),
      directSessionId: ChatJson.asNullableString(json['direct_session_id']),
      noticeMessage: ChatJson.asNullableString(json['message']),
    );
  }

  final bool handover;
  final String reply;
  final bool isClosed;
  final String? messageId;
  final String? sessionId;
  final String? directSessionId;
  final String? noticeMessage;
}

/// Respons endpoint `POST /api/v1/chat/sessions/<id>/escalate-to-seller/`.
class ChatHandoverResult {
  const ChatHandoverResult({
    required this.handover,
    required this.directSessionId,
    required this.message,
  });

  factory ChatHandoverResult.fromJson(Map<String, dynamic> json) {
    return ChatHandoverResult(
      handover: ChatJson.asBool(json['handover'], fallback: true),
      directSessionId: ChatJson.asString(json['direct_session_id']),
      message: ChatJson.asString(json['message']),
    );
  }

  final bool handover;
  final String directSessionId;
  final String message;
}

/// Respons endpoint `POST /api/v1/chat/sessions/<id>/switch-to-ai/`.
class ChatSwitchToAiResult {
  const ChatSwitchToAiResult({
    required this.message,
    required this.aiSessionId,
    required this.sessionType,
  });

  factory ChatSwitchToAiResult.fromJson(Map<String, dynamic> json) {
    return ChatSwitchToAiResult(
      message: ChatJson.asString(json['message']),
      aiSessionId: ChatJson.asString(json['ai_session_id']),
      sessionType: ChatJson.asString(json['session_type'], fallback: 'ai'),
    );
  }

  final String message;
  final String aiSessionId;
  final String sessionType;
}
