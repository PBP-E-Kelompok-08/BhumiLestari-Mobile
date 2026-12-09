import '../config/api_endpoints.dart';
import '../dashboard/dashboard_service.dart' show dashboardMap, dashboardInt;
import '../produk/model/produk.dart';
import '../services/api_client.dart';

class OrderLine {
  OrderLine(Map<String, dynamic> json)
    : productId = json['product_id'] as String?,
      name = json['product_name'] as String,
      quantity = dashboardInt(json['quantity']),
      price = dashboardInt(json['price']),
      total = dashboardInt(json['line_total']);
  final String? productId;
  final String name;
  final int quantity, price, total;
}

class StoreOrder {
  StoreOrder(Map<String, dynamic> json)
    : id = dashboardInt(json['id']),
      storeName = json['store_name'] as String,
      recipient = json['recipient_name'] as String,
      phone = json['phone'] as String,
      address = json['shipping_address'] as String,
      shipping = json['shipping_method_display'] as String,
      payment = json['payment_method_display'] as String,
      shippingCost = dashboardInt(json['shipping_cost']),
      total = dashboardInt(json['total_price']),
      status = json['status'] as String,
      statusLabel = json['status_display'] as String,
      createdAt = DateTime.parse(json['created_at'] as String),
      items = (json['items'] as List)
          .map((e) => OrderLine(dashboardMap(e)))
          .toList();
  final int id, shippingCost, total;
  final String storeName,
      recipient,
      phone,
      address,
      shipping,
      payment,
      status,
      statusLabel;
  final DateTime createdAt;
  final List<OrderLine> items;
}

class OrderPageData {
  OrderPageData(Map<String, dynamic> json)
    : count = dashboardInt(json['count']),
      hasNext = json['next'] != null,
      summary = {
        for (final status in ['diproses', 'dikirim', 'selesai'])
          status: dashboardInt(dashboardMap(json['summary'])[status]),
      },
      orders = (json['orders'] as List)
          .map((e) => StoreOrder(dashboardMap(e)))
          .toList();
  final int count;
  final bool hasNext;
  final Map<String, int> summary;
  final List<StoreOrder> orders;
}

class OrderService {
  OrderService(this.client);
  final ApiClient client;
  final _products = <String, Future<Produk>>{};
  void refreshProductPhotos() => _products.clear();

  Future<Produk> product(String id, {bool seller = false}) =>
      _products.putIfAbsent('${seller ? 'seller' : 'buyer'}:$id', () async {
        final data = dashboardMap(
          await client.getJson(
            seller ? ApiEndpoints.myProduct(id) : ApiEndpoints.product(id),
          ),
        );
        final product = Produk.fromJson(
          dashboardMap(data[seller ? 'product' : 'data']),
        );
        if (product.id != id) {
          throw const FormatException('Produk pesanan tidak sesuai.');
        }
        return product;
      });
  Future<OrderPageData> list({String? status, int page = 1}) async =>
      OrderPageData(
        dashboardMap(
          await client.getJson(
            ApiEndpoints.orders,
            queryParameters: {'page': '$page', 'status': ?status},
          ),
        ),
      );
  Future<StoreOrder> detail(int id) async => StoreOrder(
    dashboardMap(
      dashboardMap(await client.getJson(ApiEndpoints.order(id)))['order'],
    ),
  );
  Future<StoreOrder> changeStatus(int id, String action) async {
    if (!{'ship', 'complete'}.contains(action)) {
      throw ArgumentError.value(action);
    }
    return StoreOrder(
      dashboardMap(
        dashboardMap(
          await client.patchJson(
            ApiEndpoints.order(id),
            body: {'action': action},
          ),
        )['order'],
      ),
    );
  }

  Future<Produk> reviewProduct(String id) => product(id);
}
