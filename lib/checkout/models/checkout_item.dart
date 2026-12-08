class CheckoutItem {
  const CheckoutItem({
    required this.storeName,
    required this.name,
    required this.variation,
    required this.price,
    required this.quantity,
  });

  final String storeName;
  final String name;
  final String variation;
  final int price;
  final int quantity;
}
