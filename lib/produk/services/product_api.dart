import 'package:http/http.dart' as http;
import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

class ProductApi {
  final _api = ApiClient();

  Future<List<Produk>> getProducts({
    required String role,
    String keyword = '',
  }) async {
    String path = ApiEndpoints.products;
    if (role == 'seller') {
      path = ApiEndpoints.myProducts;
    }

    final hasToken = await _api.hasToken();
    final response = await _api.getJson(
      path,
      queryParameters: keyword.isEmpty ? null : {'q': keyword},
      authenticated: role == 'seller' || hasToken,
    );

    List data = [];
    if (response is List) {
      data = response;
    } else if (response is Map) {
      data = response['products'] ?? [];
    }

    List<Produk> products = [];
    for (var item in data) {
      products.add(Produk.fromJson(item));
    }
    return products;
  }

  Future<void> deleteProduct({required String role, required String id}) async {
    String path = ApiEndpoints.myProduct(id);
    if (role == 'admin') {
      path = ApiEndpoints.product(id);
    }
    await _api.deleteJson(path);
  }

  Future<void> saveProduct({
    String? id,
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
  }) async {
    String path = ApiEndpoints.myProducts;
    if (id != null) {
      path = ApiEndpoints.myProduct(id);
    }
    await _api.postMultipart(path, fields: fields, files: files);
  }

  Map<String, dynamic> toFormData(Produk product) {
    return {
      'id': product.id,
      'name': product.name,
      'description': product.description,
      'category': product.category,
      'materials': product.materials,
      'origin': product.origin,
      'price': num.tryParse('${product.price}')?.round(),
      'stock': product.stock,
      'discount': num.tryParse('${product.discount}')?.round(),
    };
  }

  String errorMessage(Object e) {
    if (e is ApiException) return e.message;
    return '$e';
  }
}
