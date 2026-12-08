import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

class CartApi {
  final _api = ApiClient();

  // 1. Ambil isi keranjang (GET /api/v1/checkout/cart/)
  Future<Map<String, dynamic>> getCart() async {
    final response = await _api.getJson(
      ApiEndpoints.cart,
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  // 2. Tambah item ke keranjang (POST /api/v1/checkout/cart/items/)
  Future<void> addToCart({
    required String productId,
    int quantity = 1,
    String? variation,
  }) async {
    await _api.postJson(
      ApiEndpoints.cartItems,
        body: {
          'product_id': productId,
          'quantity': quantity,
          'variation': variation,
        },
        authenticated: true,
            );
          }

  // 3. Ubah kuantitas item (PATCH /api/v1/checkout/cart/items/<item_id>/)
  Future<void> updateQuantity({
    required int itemId,
    required int quantity,
  }) async {
    await _api.patchJson(
      ApiEndpoints.cartItem(itemId),
      body: {'quantity': quantity},
      authenticated: true,
    );
  }

  // 4. Ubah status centang item (PATCH /api/v1/checkout/cart/selection/)
  Future<void> updateSelection({
    required List<int> itemIds,
    required bool isSelected,
  }) async {
    await _api.patchJson(
      ApiEndpoints.cartSelection,
      body: {
        'item_ids': itemIds,
        'is_selected': isSelected,
      },
      authenticated: true,
    );
  }

  // 5. Hapus item dari keranjang (DELETE /api/v1/checkout/cart/items/<item_id>/)
  Future<void> deleteItem(int itemId) async {
    await _api.deleteJson(ApiEndpoints.cartItem(itemId));
  }

  // 6. Ambil ringkasan checkout (GET /api/v1/checkout/summary/)
  Future<Map<String, dynamic>> getCheckoutSummary() async {
    final response = await _api.getJson(
      ApiEndpoints.checkoutSummary,
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  // 7. Buat pesanan baru dari form checkout (POST /api/v1/checkout/orders/)
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderData) async {
    final response = await _api.postJson(
      ApiEndpoints.orders,
      body: orderData,
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  // 8. Ambil daftar riwayat pesanan (GET /api/v1/checkout/orders/)
  Future<List<dynamic>> getOrders() async {
    final response = await _api.getJson(
      ApiEndpoints.orders,
      authenticated: true,
    );
    if (response is List) return response;
    if (response is Map) return response['orders'] ?? response['results'] ?? [];
    return [];
  }

  // 9. Ambil detail pesanan (GET /api/v1/checkout/orders/<order_id>/)
  Future<Map<String, dynamic>> getOrderDetail(int orderId) async {
    final response = await _api.getJson(
      ApiEndpoints.order(orderId),
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  String errorMessage(Object e) {
    if (e is ApiException) return e.message;
    return '$e';
  }
}