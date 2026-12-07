import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Entri Q&A basis pengetahuan bot asisten toko penjual.
class SellerKnowledgeItem {
  const SellerKnowledgeItem({
    required this.id,
    required this.question,
    required this.answer,
    this.productId,
    this.productName = '',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory SellerKnowledgeItem.fromJson(Map<String, dynamic> json) {
    return SellerKnowledgeItem(
      id: ChatJson.asInt(json['id']),
      productId: ChatJson.asNullableString(json['product_id']),
      productName: ChatJson.asString(json['product_name']),
      question: ChatJson.asString(json['question']),
      answer: ChatJson.asString(json['answer']),
      isActive: ChatJson.asBool(json['is_active'], fallback: true),
      createdAt: ChatJson.asDateTime(json['created_at']),
      updatedAt: ChatJson.asDateTime(json['updated_at']),
    );
  }

  final int id;
  final String? productId;
  final String productName;
  final String question;
  final String answer;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get targetLabel {
    if (productName.trim().isNotEmpty) return productName.trim();
    if (productId != null && productId!.trim().isNotEmpty) return productId!;
    return 'Umum Toko';
  }
}

/// Respons toggle status `is_active` pada `/api/v1/chat/seller/knowledge/<id>/toggle/`.
class SellerKnowledgeToggleResult {
  const SellerKnowledgeToggleResult({
    required this.id,
    required this.isActive,
    required this.message,
  });

  factory SellerKnowledgeToggleResult.fromJson(Map<String, dynamic> json) {
    return SellerKnowledgeToggleResult(
      id: ChatJson.asInt(json['id']),
      isActive: ChatJson.asBool(json['is_active']),
      message: ChatJson.asString(json['message']),
    );
  }

  final int id;
  final bool isActive;
  final String message;
}
