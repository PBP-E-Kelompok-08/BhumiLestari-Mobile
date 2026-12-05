import 'package:json_annotation/json_annotation.dart';

part 'produk.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ProdukSeller {
  const ProdukSeller({this.id = 0, this.storeName = ''});

  factory ProdukSeller.fromJson(Map<String, dynamic> json) =>
      _$ProdukSellerFromJson(json);

  @JsonKey(defaultValue: 0)
  final int id;

  @JsonKey(defaultValue: '')
  final String storeName;

  Map<String, dynamic> toJson() => _$ProdukSellerToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class Produk {
  const Produk({
    required this.name,
    required this.description,
    this.id,
    this.category = '',
    this.categoryDisplay = '',
    this.materials = const [],
    this.origin = '',
    this.ecoFeatures = const [],
    this.price = 0,
    this.discount = 0,
    this.finalPrice = 0,
    this.stock = 0,
    this.imageUrl = '',
    this.status = '',
    this.verificationSummary = '',
    this.seller,
    this.rating = 0,
    this.reviewCount = 0,
    this.createdAt = '',
  });

  factory Produk.fromJson(Map<String, dynamic> json) => _$ProdukFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;

  final String name;

  @JsonKey(defaultValue: '')
  final String description;

  @JsonKey(defaultValue: '')
  final String category;

  @JsonKey(defaultValue: [])
  final List<String> materials;

  @JsonKey(defaultValue: '')
  final String origin;

  @JsonKey(defaultValue: [])
  final List<String> ecoFeatures;

  @JsonKey(defaultValue: 0.0)
  final double price;

  @JsonKey(defaultValue: 0.0)
  final double discount;

  @JsonKey(defaultValue: 0)
  final int stock;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;

  @JsonKey(includeToJson: false, defaultValue: 0.0)
  final double finalPrice;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String imageUrl;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String status;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String verificationSummary;

  @JsonKey(includeToJson: false)
  final ProdukSeller? seller;

  @JsonKey(includeToJson: false, defaultValue: 0.0)
  final double rating;

  @JsonKey(includeToJson: false, defaultValue: 0)
  final int reviewCount;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String createdAt;

  Map<String, dynamic> toJson() => _$ProdukToJson(this);
}
