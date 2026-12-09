import 'package:bhumilestari_mobile/produk/screens/produk_form.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/services/product_api.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:bhumilestari_mobile/produk/widgets/produk_card.dart';

class ProdukPage extends StatefulWidget {
  const ProdukPage({super.key});

  @override
  State<ProdukPage> createState() => _ProdukPageState();
}

class _ProdukPageState extends State<ProdukPage> {
  final _productApi = ProductApi();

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
    if (!mounted) return;
    if (user != null) {
      setState(() {
        _role = '${user['role'] ?? 'buyer'}';
        _name = '${user['full_name'] ?? user['name'] ?? user['store_name'] ?? user['username'] ?? 'Pengguna'}'; 
      });
    }
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final products = await _productApi.getProducts(
        role: _role,
        keyword: _keyword,
      );

      if (!mounted) return;
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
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

  Future<void> _addProduct() async {
    final hasil = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProdukFormPage()),
    );
    if (hasil == true) _loadProducts();
  }

  Future<void> _editProduct(Produk product) async {
    final hasil = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProdukFormPage(product: _productApi.toFormData(product)),
      ),
    );
    if (hasil == true) _loadProducts();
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
            child: const Text('Ya, Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _productApi.deleteProduct(role: _role, id: '${product.id}');
      _showMessage('Produk dihapus');
      _loadProducts();
    } catch (e) {
      _showMessage('Gagal menghapus: ${_productApi.errorMessage(e)}');
    }
  }

  AppUserRole _getRole() {
    if (_role == 'seller') return AppUserRole.seller;
    if (_role == 'buyer') return AppUserRole.buyer;
    if (_role == 'admin') return AppUserRole.admin;
    return AppUserRole.guest;
  }

  Widget _buildMessage(String text) {
    return Center(child: Text(text, style: GoogleFonts.prompt()));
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
              style: GoogleFonts.prompt(),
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

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
      child: ListView.builder(
        itemCount: _products.length,
        itemBuilder: (context, index) {
          return ProdukCard(
            produk: _products[index],
            role: _role,
            onDelete: () => _deleteProduct(_products[index]),
            onEdit: () => _editProduct(_products[index]),
            onReviewsClosed: _loadProducts,
          );
        },
      ),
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

    Widget? addButton;
    if (_role == 'seller') {
      addButton = FloatingActionButton(
        onPressed: _addProduct,
        backgroundColor: const Color(0xFF6B8B7D),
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
                    style: GoogleFonts.prompt(fontSize: 12),
                    decoration: const InputDecoration(
                      hintText: 'Cari produk di sini',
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
