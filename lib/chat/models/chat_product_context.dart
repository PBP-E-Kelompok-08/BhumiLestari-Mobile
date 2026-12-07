import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Konteks produk yang terlampir pada sesi percakapan AI atau direct chat.
class ChatProductContext {
  const ChatProductContext({
    required this.productId,
    this.productName = '',
  });

  factory ChatProductContext.fromJson(Map<String, dynamic> json) {
    return ChatProductContext(
      productId: ChatJson.asString(json['product_id']),
      productName: ChatJson.asString(json['product_name']),
    );
  }

  static List<ChatProductContext> listFromJson(Object? raw) {
    return ChatJson.asMapList(raw)
        .map(ChatProductContext.fromJson)
        .where((item) => item.productId.isNotEmpty)
        .toList(growable: false);
  }

  final String productId;
  final String productName;

  String get displayLabel =>
      productName.trim().isNotEmpty ? productName.trim() : productId;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'product_name': productName,
  };
}
