import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/cart/models/cart_item.dart';
import 'package:bhumilestari_mobile/cart/services/cart_api.dart';
import 'package:bhumilestari_mobile/cart/widgets/cart_header.dart';
import 'package:bhumilestari_mobile/cart/widgets/cart_item_card.dart';
import 'package:bhumilestari_mobile/cart/widgets/cart_summary.dart';
import 'package:bhumilestari_mobile/checkout/checkout.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final CartApi _cartApi = CartApi();

  List<CartItem> items = [];
  bool _isLoading = true;
  String? _errorMessage;

  static const Color bgColor = Color(0xFFE9F3CF);
  static const Color primaryColor = Color(0xFF4D665D);

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _cartApi.getCart();

      final rawItems =
          response['items'] ??
          response['cart_items'] ??
          response['results'] ??
          [];

      setState(() {
        items = (rawItems as List)
            .map((item) => CartItem.fromJson(item))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _cartApi.errorMessage(e);
        _isLoading = false;
      });
    }
  }

  int get total {
    return items
        .where((item) => item.isSelected)
        .fold(0, (sum, item) => sum + item.price * item.quantity);
  }

  int get selectedCount {
    return items.where((item) => item.isSelected).length;
  }

  bool get isAllSelected {
    return items.isNotEmpty && items.every((item) => item.isSelected);
  }

  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp. $formatted';
  }

  Future<void> _syncSelection() async {
    final selectedIds = items
        .where((item) => item.isSelected)
        .map((item) => item.id)
        .toList();

    await _cartApi.updateSelection(selectedIds);
  }

  Future<void> toggleAll(bool? value) async {
    setState(() {
      for (final item in items) {
        item.isSelected = value ?? false;
      }
    });

    try {
      await _syncSelection();
    } catch (e) {
      _showError(_cartApi.errorMessage(e));
      await _loadCart();
    }
  }

  Future<void> toggleItem(CartItem item, bool? value) async {
    setState(() {
      item.isSelected = value ?? false;
    });

    try {
      await _syncSelection();
    } catch (e) {
      _showError(_cartApi.errorMessage(e));
      await _loadCart();
    }
  }

  // Popup konfirmasi saat quantity turun ke 0.
  Future<bool?> _confirmRemove(CartItem item) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8EB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        title: Text(
          'Hapus dari keranjang?',
          style: GoogleFonts.prompt(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        content: Text(
          '${item.name} akan dihapus dari keranjang.',
          style: GoogleFonts.prompt(
            fontSize: 12,
            color: const Color(0xFF4A4A4A),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Batal',
              style: GoogleFonts.prompt(fontSize: 12, color: primaryColor),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC94A4A),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Hapus',
              style: GoogleFonts.prompt(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> changeQuantity(CartItem item, int change) async {
    final oldQuantity = item.quantity;
    final newQuantity = oldQuantity + change;

    if (newQuantity < 0) return;

    // Jika quantity menjadi 0, tanya dulu sebelum menghapus dari keranjang.
    // Kalau dibatalkan, quantity tetap seperti semula.
    if (newQuantity == 0) {
      final confirmed = await _confirmRemove(item);
      if (confirmed != true || !mounted) return;

      try {
        await _cartApi.deleteItem(item.id);

        if (!mounted) return;

        setState(() {
          items.removeWhere((element) => element.id == item.id);
        });
      } catch (e) {
        if (!mounted) return;
        _showError(_cartApi.errorMessage(e));
      }

      return;
    }

    setState(() {
      item.quantity = newQuantity;
    });

    try {
      await _cartApi.updateQuantity(
        itemId: item.id,
        quantity: newQuantity,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        item.quantity = oldQuantity;
      });

      _showError(_cartApi.errorMessage(e));
    }
  }

  Future<void> _goToCheckout() async {
    try {
      await _syncSelection();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CheckoutPage()),
      );

      if (mounted) {
        await _loadCart();
      }
    } catch (e) {
      _showError(_cartApi.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            const CartHeader(),
            Expanded(child: _buildContent()),
            if (!_isLoading && _errorMessage == null && items.isNotEmpty)
              CartSummary(
                total: total,
                isAllSelected: isAllSelected,
                selectedCount: selectedCount,
                formatRupiah: formatRupiah,
                onToggleAll: toggleAll,
                onCheckout: _goToCheckout,
              ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        role: AppUserRole.buyer,
        currentRoute: AppRouteNames.cart,
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _loadCart,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return const Center(child: Text('Keranjang masih kosong'));
    }

    return RefreshIndicator(
      onRefresh: _loadCart,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 5, bottom: 8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];

          return CartItemCard(
            item: item,
            formatRupiah: formatRupiah,
            onSelectionChanged: (value) => toggleItem(item, value),
            onDecrease: () => changeQuantity(item, -1),
            onIncrease: () => changeQuantity(item, 1),
          );
        },
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}