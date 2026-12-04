import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/model/produk.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:bhumilestari_mobile/widgets/produk_card.dart';

class ProdukPage extends StatefulWidget {
  const ProdukPage({super.key});

  @override
  State<ProdukPage> createState() => _ProdukPageState();
}

class _ProdukPageState extends State<ProdukPage> {
  final _api = ApiClient();

  List<Produk> _products = [];
  bool _isLoading = true;
  bool _hasError = false;

  String _keyword = '';
  String _role = 'guest';
  String _name = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await UserSession.currentUser();
    if (user != null) {
      setState(() {
        _role = '${user['role'] ?? 'buyer'}';
        _name = '${user['full_name'] ?? user['name'] ?? user['name']}';
      });
    }
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      String path = '/api/v1/products/';
      if (_role == 'seller') {
        path = '/api/v1/products/mine/';
      }

      final hasToken = await _api.hasToken();
      final response = await _api.getJson(
        path,
        queryParameters: _keyword.isEmpty ? null : {'q': _keyword},
        authenticated: _role == 'seller' || hasToken,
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

      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteProduct(Produk product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Produk ${product.name} akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      String path = '/api/v1/products/mine/${product.id}/';
      if (_role == 'admin') {
        path = '/api/v1/products/${product.id}/'; // cek dulu di urls.py Django
      }
      await _api.deleteJson(path);
      _showMessage('Produk dihapus');
      _loadProducts();
    } catch (e) {
      _showMessage('Gagal menghapus: ${apiErrorMessage(e)}');
    }
  }

  // Ubah String role jadi enum untuk navbar
  AppUserRole _getRole() {
    if (_role == 'seller') return AppUserRole.seller;
    if (_role == 'buyer') return AppUserRole.buyer;
    if (_role == 'admin') return AppUserRole.admin;
    return AppUserRole.guest;
  }

  // Banner untuk seller kalau ada produk yang masih pending
  Widget _buildPendingBanner(int count) {
    if (count == 0) {
      return const SizedBox();
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(12),
      color: const Color(0xFFF5E3B5),
      child: Text(
        '$count produk menunggu verifikasi admin.',
        style: GoogleFonts.changa(fontSize: 12),
      ),
    );
  }

  Widget _buildMessage(String text) {
    return Center(child: Text(text, style: GoogleFonts.changa()));
  }

  Widget _buildProductList() {
    if (_isLoading) {
      return _buildMessage('Memuat produk...');
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Gagal memuat produk. Coba lagi.',
              style: GoogleFonts.changa(),
            ),
            ElevatedButton(
              onPressed: _loadProducts,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      if (_keyword.isEmpty) {
        return _buildMessage('Belum ada produk.');
      }
      return _buildMessage('Produk tidak ditemukan.');
    }

    // Hitung produk pending (hanya untuk seller)
    int pendingCount = 0;
    if (_role == 'seller') {
      for (var p in _products) {
        if (p.status == 'pending') {
          pendingCount++;
        }
      }
    }

    return Column(
      children: [
        _buildPendingBanner(pendingCount),
        Expanded(
          child: ListView.builder(
            itemCount: _products.length,
            itemBuilder: (context, index) {
              return ProdukCard(
                produk: _products[index],
                role: _role,
                onDelete: () => _deleteProduct(_products[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String greeting = 'Selamat Datang Tamu!';
    if (_role == 'admin') {
      greeting = 'Selamat Datang Etmin!';
    } else if (_name != '') {
      greeting = 'Selamat Datang $_name!';
    }

    String hint = 'Cari produk di sini';
    if (_role == 'seller') {
      hint = 'Cari produk Anda di sini';
    }

    // Tombol tambah hanya untuk seller
    Widget? addButton;
    if (_role == 'seller') {
      addButton = FloatingActionButton(
        onPressed: () => _showMessage('Belum tersedia'),
        backgroundColor: const Color(0xFF6B8B7D),
        foregroundColor: const Color(0xFFF5EBC0),
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 32),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE9F3D2),
      bottomNavigationBar: AppBottomNavigationBar(
        role: _getRole(),
        currentRoute: AppRouteNames.products,
        profileLabel: _name,
      ),
      floatingActionButton: addButton,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: GoogleFonts.changa(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    style: GoogleFonts.changa(fontSize: 12),
                    decoration: InputDecoration(
                      hintText: hint,
                      filled: true,
                      fillColor: Colors.white,
                      border: InputBorder.none,
                    ),
                    onChanged: (text) {
                      _keyword = text.trim();
                      _loadProducts();
                    },
                  ),
                ],
              ),
            ),
            Expanded(child: _buildProductList()),
          ],
        ),
      ),
    );
  }
}
