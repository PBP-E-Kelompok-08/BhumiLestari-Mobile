import 'package:http/http.dart' as http;

import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';

/// Metode pembayaran milik user. Nomor lengkap sengaja tidak disimpan di
/// sini: UI cukup menampilkan [maskedNumber] dari server.
class PaymentMethodItem {
  const PaymentMethodItem({
    required this.id,
    required this.methodType,
    required this.provider,
    required this.maskedNumber,
  });

  factory PaymentMethodItem.fromJson(Map<String, dynamic> json) =>
      PaymentMethodItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        methodType: '${json['method_type'] ?? ''}',
        provider: '${json['provider'] ?? ''}',
        maskedNumber: '${json['masked_number'] ?? ''}',
      );

  final int id;
  final String methodType;
  final String provider;
  final String maskedNumber;

  String get typeLabel => switch (methodType) {
    'bank' => 'Bank',
    'ewallet' => 'E-Wallet',
    'qris' => 'QRIS',
    _ => methodType,
  };
}

class PaymentMethodsData {
  const PaymentMethodsData({required this.providers, required this.methods});

  /// Contoh: {'bank': ['BCA', ...], 'ewallet': ['Gopay', ...]}
  final Map<String, List<String>> providers;
  final List<PaymentMethodItem> methods;
}

/// Pemanggil endpoint pengaturan akun (/api/v1/users/...).
/// Semua validasi utama tetap di server; hasil error dibaca lewat
/// `apiErrorMessage` di user_session.dart.
class AccountService {
  const AccountService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchProfile() async {
    final response = await _apiClient.getJson(ApiEndpoints.profile);
    return response is Map<String, dynamic> ? response : <String, dynamic>{};
  }

  /// Simpan nama/telepon/alamat, dan logo kalau [logo] diisi.
  /// Mengembalikan data user terbaru dari server.
  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String phone,
    required String address,
    http.MultipartFile? logo,
  }) async {
    final fields = {'name': name, 'phone': phone, 'address': address};
    final Object? response;
    if (logo == null) {
      response = await _apiClient.patchJson(ApiEndpoints.profile, body: fields);
    } else {
      response = await _apiClient.postMultipart(
        ApiEndpoints.profile,
        method: 'PATCH',
        fields: fields,
        files: [logo],
      );
    }
    final user = response is Map<String, dynamic> ? response['user'] : null;
    return user is Map<String, dynamic> ? user : <String, dynamic>{};
  }

  Future<String> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.password,
      body: {
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
    return _detail(response, 'Password berhasil diperbarui.');
  }

  Future<PaymentMethodsData> fetchPaymentMethods() async {
    final response = await _apiClient.getJson(ApiEndpoints.paymentMethods);
    final data = response is Map<String, dynamic>
        ? response
        : <String, dynamic>{};

    final providers = <String, List<String>>{};
    final rawProviders = data['providers'];
    if (rawProviders is Map) {
      rawProviders.forEach((type, list) {
        if (list is List) {
          providers['$type'] = list.map((p) => '$p').toList();
        }
      });
    }

    final rawMethods = data['payment_methods'];
    final methods = rawMethods is List
        ? rawMethods
              .whereType<Map<String, dynamic>>()
              .map(PaymentMethodItem.fromJson)
              .toList()
        : <PaymentMethodItem>[];

    return PaymentMethodsData(providers: providers, methods: methods);
  }

  Future<String> addPaymentMethod({
    required String methodType,
    required String provider,
    required String accountNumber,
  }) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.paymentMethods,
      body: {
        'method_type': methodType,
        'provider': provider,
        'account_number': accountNumber,
      },
    );
    return _detail(response, 'Metode pembayaran ditambahkan');
  }

  Future<String> deletePaymentMethod(int id) async {
    final response = await _apiClient.deleteJson(
      ApiEndpoints.paymentMethod(id),
    );
    return _detail(response, 'Metode pembayaran dihapus.');
  }

  /// Hapus akun permanen. Server ikut menghapus token login.
  Future<String> deleteAccount(String password) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.deleteAccount,
      body: {'password': password},
    );
    return _detail(response, 'Akun Anda berhasil dihapus.');
  }

  String _detail(Object? response, String fallback) {
    final detail = response is Map<String, dynamic> ? response['detail'] : null;
    return detail is String ? detail : fallback;
  }
}
