import 'package:bhumilestari_mobile/chat/models/chat_message.dart';
import 'package:bhumilestari_mobile/chat/models/chat_product_context.dart';
import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Data partisipan sesi (pembeli atau penjual).
class ChatParticipant {
  const ChatParticipant({
    required this.id,
    required this.email,
    this.name = '',
    this.storeName = '',
    this.botName = 'BhumiBot',
    this.isAutoReplyEnabled = true,
  });

  factory ChatParticipant.fromJson(Map<String, dynamic> json) {
    return ChatParticipant(
      id: ChatJson.asInt(json['id']),
      email: ChatJson.asString(json['email']),
      name: ChatJson.asString(json['name']),
      storeName: ChatJson.asString(json['store_name']),
      botName: ChatJson.asString(json['bot_name'], fallback: 'BhumiBot'),
      isAutoReplyEnabled: ChatJson.asBool(
        json['is_auto_reply_enabled'],
        fallback: true,
      ),
    );
  }

  final int id;
  final String email;
  final String name;
  final String storeName;
  final String botName;
  final bool isAutoReplyEnabled;

  String get displayName {
    if (storeName.trim().isNotEmpty) return storeName.trim();
    if (name.trim().isNotEmpty) return name.trim();
    if (email.trim().isNotEmpty) return email.split('@').first;
    return 'Pengguna';
  }
}

/// Rating & ulasan sesi percakapan.
class ChatRating {
  const ChatRating({
    required this.rating,
    this.sessionId,
    this.feedback = '',
    this.createdAt,
  });

  factory ChatRating.fromJson(Map<String, dynamic> json) {
    return ChatRating(
      sessionId: ChatJson.asNullableString(json['session_id']),
      rating: ChatJson.asInt(json['rating']),
      feedback: ChatJson.asString(json['feedback']),
      createdAt: ChatJson.asDateTime(json['created_at']),
    );
  }

  final String? sessionId;
  final int rating;
  final String feedback;
  final DateTime? createdAt;
}

/// Ringkasan pesan terakhir pada inbox sesi atau daftar channel.
class ChatLastMessage {
  const ChatLastMessage({
    required this.content,
    this.senderType,
    this.createdAt,
  });

  static ChatLastMessage? tryFromJson(Object? raw) {
    if (raw == null) return null;
    final map = ChatJson.asMap(raw);
    if (map['content'] == null) return null;
    return ChatLastMessage(
      content: ChatJson.asString(map['content']),
      senderType: ChatJson.asNullableString(map['sender_type']),
      createdAt: ChatJson.asDateTime(map['created_at']),
    );
  }

  final String content;
  final String? senderType;
  final DateTime? createdAt;
}

/// Ringkasan satu item sesi di inbox pembeli maupun penjual.
class ChatSessionSummary {
  const ChatSessionSummary({
    required this.id,
    required this.sessionType,
    required this.status,
    this.seller,
    this.buyer,
    this.unreadCount = 0,
    this.isArchived = false,
    this.productContexts = const [],
    this.lastMessage,
    this.updatedAt,
  });

  factory ChatSessionSummary.fromJson(Map<String, dynamic> json) {
    final sellerMap = json['seller'] is Map
        ? ChatJson.asMap(json['seller'])
        : null;
    final buyerMap = json['buyer'] is Map
        ? ChatJson.asMap(json['buyer'])
        : null;

    return ChatSessionSummary(
      id: ChatJson.asString(json['id']),
      // Seller inbox tidak mengirim session_type dan selalu bertipe direct.
      sessionType: ChatJson.asString(
        json['session_type'],
        fallback: 'direct',
      ),
      status: ChatJson.asString(json['status'], fallback: 'active'),
      seller: sellerMap == null ? null : ChatParticipant.fromJson(sellerMap),
      buyer: buyerMap == null ? null : ChatParticipant.fromJson(buyerMap),
      unreadCount: ChatJson.asInt(json['unread_count']),
      isArchived: ChatJson.asBool(json['is_archived']),
      productContexts: ChatProductContext.listFromJson(
        json['product_contexts'],
      ),
      lastMessage: ChatLastMessage.tryFromJson(json['last_message']),
      updatedAt: ChatJson.asDateTime(json['updated_at']),
    );
  }

  final String id;
  final String sessionType;
  final String status;
  final ChatParticipant? seller;
  final ChatParticipant? buyer;
  final int unreadCount;
  final bool isArchived;
  final List<ChatProductContext> productContexts;
  final ChatLastMessage? lastMessage;
  final DateTime? updatedAt;
}

/// Detail lengkap sesi dan daftar pesan dari `GET /api/v1/chat/sessions/<id>/messages/`.
class ChatSessionDetail {
  const ChatSessionDetail({
    required this.id,
    required this.sessionType,
    required this.status,
    required this.handoverReason,
    required this.isArchivedByBuyer,
    required this.isArchivedBySeller,
    required this.buyer,
    required this.seller,
    this.originSessionId,
    this.productContexts = const [],
    this.rating,
    this.messages = const [],
  });

  factory ChatSessionDetail.fromJson(Map<String, dynamic> json) {
    final sessionMap = ChatJson.asMap(json['session']);
    final ratingRaw = sessionMap['rating'];

    return ChatSessionDetail(
      id: ChatJson.asString(sessionMap['id']),
      sessionType: ChatJson.asString(
        sessionMap['session_type'],
        fallback: 'direct',
      ),
      status: ChatJson.asString(sessionMap['status'], fallback: 'active'),
      handoverReason: ChatJson.asString(
        sessionMap['handover_reason'],
        fallback: 'none',
      ),
      originSessionId: ChatJson.asNullableString(
        sessionMap['origin_session_id'],
      ),
      isArchivedByBuyer: ChatJson.asBool(sessionMap['is_archived_by_buyer']),
      isArchivedBySeller: ChatJson.asBool(sessionMap['is_archived_by_seller']),
      buyer: ChatParticipant.fromJson(ChatJson.asMap(sessionMap['buyer'])),
      seller: ChatParticipant.fromJson(ChatJson.asMap(sessionMap['seller'])),
      productContexts: ChatProductContext.listFromJson(
        sessionMap['product_contexts'],
      ),
      rating: ratingRaw is Map
          ? ChatRating.fromJson(ChatJson.asMap(ratingRaw))
          : null,
      messages: ChatJson.asMapList(
        json['messages'],
      ).map(ChatMessage.fromJson).toList(growable: false),
    );
  }

  final String id;
  final String sessionType;
  final String status;
  final String handoverReason;
  final String? originSessionId;
  final bool isArchivedByBuyer;
  final bool isArchivedBySeller;
  final ChatParticipant buyer;
  final ChatParticipant seller;
  final List<ChatProductContext> productContexts;
  final ChatRating? rating;
  final List<ChatMessage> messages;

  bool get isAiSession => sessionType == 'ai';
  bool get isDirectSession => sessionType == 'direct';
  bool get isResolved => status == 'resolved';
}

/// Respons inisialisasi sesi AI dari `POST /api/v1/chat/sessions/ai/`.
class AiSessionInitResult {
  const AiSessionInitResult({
    required this.sessionId,
    required this.sessionType,
    required this.seller,
    this.productContexts = const [],
  });

  factory AiSessionInitResult.fromJson(Map<String, dynamic> json) {
    return AiSessionInitResult(
      sessionId: ChatJson.asString(json['session_id']),
      sessionType: ChatJson.asString(json['session_type'], fallback: 'ai'),
      seller: ChatParticipant.fromJson(ChatJson.asMap(json['seller'])),
      productContexts: ChatProductContext.listFromJson(
        json['product_contexts'],
      ),
    );
  }

  final String sessionId;
  final String sessionType;
  final ChatParticipant seller;
  final List<ChatProductContext> productContexts;
}
