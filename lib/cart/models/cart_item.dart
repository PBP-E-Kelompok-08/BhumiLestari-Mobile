class CartItem {
  CartItem({
    required this.id,
    required this.storeName,
    required this.name,
    required this.variation,
    required this.price,
    this.imageUrl,
    this.quantity = 1,
    this.isSelected = true,
  });

  final int id;
  final String storeName;
  final String name;
  final String variation;
  final int price;
  final String? imageUrl;

  int quantity;
  bool isSelected;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final product = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : <String, dynamic>{};

    return CartItem(
      id: json['id'] ?? 0,
      storeName: product['seller']?['store_name'] ?? 'Toko BhumiLestari',
      name: json['product_name'] ?? product['name'] ?? 'Produk',
      variation:
          json['variation'] != null && json['variation'].toString().isNotEmpty
          ? 'Variations: ${json['variation']}'
          : 'Variations: Standar',
      price: (num.tryParse('${product['final_price'] ?? 0}') ?? 0).round(),
      imageUrl: json['image_url'] ?? product['image_url'] ?? product['image'],
      quantity: json['quantity'] ?? 1,
      isSelected: json['is_selected'] ?? true,
    );
  }
}
