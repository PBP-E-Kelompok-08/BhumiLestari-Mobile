import 'package:json_annotation/json_annotation.dart';
part 'produk_verif.g.dart';

enum VerifStatus { pending, verified, rejected, expired }

@JsonSerializable(fieldRename: FieldRename.snake)
class VerifSeller {
  const VerifSeller({this.storeName = ''});

  factory VerifSeller.fromJson(Map<String, dynamic> json) =>
      _$VerifSellerFromJson(json);

  @JsonKey(defaultValue: '')
  final String storeName;

  Map<String, dynamic> toJson() => _$VerifSellerToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class VerifProduct {
  const VerifProduct({
    required this.id,
    required this.name,
    required this.seller,
    required this.createdAt,
    required this.status,
    this.verificationSummary = '',
    this.hasDocument = false,
    this.documentUrl,
  });

  factory VerifProduct.fromJson(Map<String, dynamic> json) =>
      _$VerifProductFromJson(json);

  final String id;
  final String name;
  final VerifSeller seller;
  final String createdAt;
  final VerifStatus status;

  @JsonKey(defaultValue: '')
  final String verificationSummary;

  @JsonKey(name: 'verification_document_uploaded', defaultValue: false)
  final bool hasDocument;

  @JsonKey(name: 'verification_document_url')
  final String? documentUrl;

  DateTime get createdDate => DateTime.parse(createdAt).toLocal();

  Map<String, dynamic> toJson() => _$VerifProductToJson(this);
}
