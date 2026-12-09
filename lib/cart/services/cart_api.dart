import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

class CartApi {
  final _api = ApiClient();

  // Ambil isi keranjang 
  Future<Map<String, dynamic>> getCart() async {
    final response = await _api.getJson(ApiEndpoints.cart, authenticated: true);
    return response is Map<String, dynamic> ? response : {};
  }

  // Tambah item ke keranjang 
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

  // Ubah kuantitas item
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

  // Simpan item yang dicentang 
  Future<void> updateSelection(List<int> selectedIds) async {
    await _api.patchJson(
      ApiEndpoints.cartSelection,
      body: {'selected_ids': selectedIds},
      authenticated: true,
    );
  }

  // Hapus item dari keranjang
  Future<void> deleteItem(int itemId) async {
    await _api.deleteJson(ApiEndpoints.cartItem(itemId));
  }

  // Ambil ringkasan checkout 
  Future<Map<String, dynamic>> getCheckoutSummary() async {
    final response = await _api.getJson(
      ApiEndpoints.checkoutSummary,
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  // Buat pesanan baru dari form checkout 
  Future<Map<String, dynamic>> createOrder(
    Map<String, dynamic> orderData,
  ) async {
    final response = await _api.postJson(
      ApiEndpoints.orders,
      body: orderData,
      authenticated: true,
    );
    return response is Map<String, dynamic> ? response : {};
  }

  // Ambil daftar riwayat pesanan
  Future<Map<String, dynamic>> getOrders({
    String? status,
    int page = 1,
  }) async {
    final query = <String, String>{
      'page': '$page',
      if (status != null && status.isNotEmpty) 'status': status,
    };

    final response = await _api.getJson(
      '${ApiEndpoints.orders}?${Uri(queryParameters: query).query}',
      authenticated: true,
    );

    return response is Map<String, dynamic> ? response : {};
  }

  // Ambil detail pesanan 
  Future<Map<String, dynamic>> getOrderDetail(int orderId) async {
    final response = await _api.getJson(
      ApiEndpoints.order(orderId),
      authenticated: true,
    );

    if (response is Map<String, dynamic>) {
      final order = response['order'];
      return order is Map<String, dynamic> ? order : response;
    }

    return {};
  }

  // Ubah status pesanan
  Future<Map<String, dynamic>> updateOrderStatus({
    required int orderId,
    required String action,
  }) async {
    final response = await _api.patchJson(
      ApiEndpoints.order(orderId),
      body: {'action': action},
      authenticated: true,
    );

    return response is Map<String, dynamic> ? response : {};
  }

  String errorMessage(Object e) {
    if (e is ApiException) return e.message;
    return '$e';
  }
}
