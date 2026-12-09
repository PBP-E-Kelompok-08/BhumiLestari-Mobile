import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Item hasil pencarian atau rekomendasi penjual dari `GET /api/v1/chat/sellers/search/`.
class ChatSellerOption {
  const ChatSellerOption({
    required this.id,
    required this.storeName,
    required this.email,
    required this.initial,
  });

  factory ChatSellerOption.fromJson(Map<String, dynamic> json) {
    final storeName = ChatJson.asString(json['store_name']);
    final rawInitial = ChatJson.asString(json['initial']);
    final fallbackInitial = storeName.isNotEmpty
        ? storeName[0].toUpperCase()
        : 'T';
    return ChatSellerOption(
      id: ChatJson.asInt(json['id']),
      storeName: storeName,
      email: ChatJson.asString(json['email']),
      initial: rawInitial.isNotEmpty ? rawInitial : fallbackInitial,
    );
  }

  final int id;
  final String storeName;
  final String email;
  final String initial;
}
