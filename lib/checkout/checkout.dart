import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/cart/services/cart_api.dart';
import 'package:bhumilestari_mobile/checkout/models/checkout_item.dart';
import 'package:bhumilestari_mobile/checkout/models/payment_option.dart';
import 'package:bhumilestari_mobile/checkout/models/shipping_option.dart';
import 'package:bhumilestari_mobile/checkout/widgets/checkout_address.dart';
import 'package:bhumilestari_mobile/checkout/widgets/checkout_product_card.dart';
import 'package:bhumilestari_mobile/checkout/widgets/checkout_summary.dart';
import 'package:bhumilestari_mobile/checkout/widgets/payment_section.dart';
import 'package:bhumilestari_mobile/checkout/widgets/shipping_section.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:bhumilestari_mobile/checkout/widgets/edit_address_sheet.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final CartApi _cartApi = CartApi();

  List<CheckoutItem> items = [];
  int storeCount = 0;

  bool _isLoading = true;
  bool _submitting = false;

  static const shippingKeys = [
    'reguler',
    'kargo',
    'express',
    'same_day',
  ];

  String recipientName = 'Nama penerima';
  String phoneNumber = '';
  String address = 'Alamat pengiriman';

  int selectedPayment = 0;
  int selectedShipping = 0;

  final List<PaymentOption> paymentOptions = const [
    PaymentOption(name: 'E-Wallet', value: 'ewallet'),
    PaymentOption(name: 'QRIS', value: 'qris'),
    PaymentOption(name: 'Transfer Bank', value: 'transfer'),
    PaymentOption(name: 'Cash On Delivery', value: 'cod'),
  ];

  final List<ShippingOption> shippingOptions = const [
    ShippingOption(
      name: 'Reguler',
      estimate: 'Estimasi 3–4 hari',
      price: 7000,
      icon: Icons.local_shipping,
    ),
    ShippingOption(
      name: 'Kargo',
      estimate: 'Estimasi 5–7 hari',
      price: 15000,
      icon: Icons.inventory_2_outlined,
    ),
    ShippingOption(
      name: 'Express',
      estimate: 'Estimasi 1–2 hari',
      price: 20000,
      icon: Icons.bolt,
    ),
    ShippingOption(
      name: 'Same Day',
      estimate: 'Sampai di hari yang sama',
      price: 30000,
      icon: Icons.delivery_dining,
    ),
  ];

  int get totalItems {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  int get subtotal {
    return items.fold(
      0,
      (sum, item) => sum + item.price * item.quantity,
    );
  }

  int get shippingCost {
    return shippingOptions[selectedShipping].price * storeCount;
  }

  int get total => subtotal + shippingCost;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp. $formatted';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _loadSummary() async {
    try {
      final data = await _cartApi.getCheckoutSummary();
      final defaults = data['recipient_defaults'] ?? {};
      final rawItems = data['items'] ?? [];

      String pick(dynamic value, String fallback) {
        if (value == null || value.toString().trim().isEmpty) {
          return fallback;
        }
        return value.toString();
      }

      final loadedItems = (rawItems as List).map((rawItem) {
        final product = rawItem['product'] is Map<String, dynamic>
            ? rawItem['product'] as Map<String, dynamic>
            : <String, dynamic>{};

        return CheckoutItem(
          storeName:
              product['seller']?['store_name'] ?? 'Toko BhumiLestari',
          name: rawItem['product_name'] ?? product['name'] ?? 'Produk',
          variation: rawItem['variation'] != null &&
                  rawItem['variation'].toString().isNotEmpty
              ? 'Variations: ${rawItem['variation']}'
              : 'Variations: Standar',
          price: (num.tryParse(
                    '${product['final_price'] ?? 0}',
                  ) ??
                  0)
              .round(),
          quantity: rawItem['quantity'] ?? 1,
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        recipientName = pick(defaults['name'], 'Nama penerima');
        phoneNumber = pick(defaults['phone'], '');
        address = pick(defaults['address'], 'Alamat pengiriman');
        storeCount = data['store_count'] ?? 0;
        items = loadedItems;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(_cartApi.errorMessage(e));
    }
  }

  Future<void> _buatPesanan() async {
    if (recipientName.trim().isEmpty ||
        recipientName == 'Nama penerima' ||
        phoneNumber.trim().isEmpty ||
        address.trim().isEmpty ||
        address == 'Alamat pengiriman') {
      _showMessage('Alamat belum lengkap.');
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      await _cartApi.createOrder({
        'recipient_name': recipientName,
        'phone': phoneNumber,
        'shipping_address': address,
        'shipping_method': shippingKeys[selectedShipping],
        'payment_method': paymentOptions[selectedPayment].value,
      });

      if (!mounted) return;

      _showMessage('Pesanan berhasil dibuat');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
      });

      _showMessage(_cartApi.errorMessage(e));
    }
  }

  Future<void> showEditAddressSheet() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => EditAddressSheet(
        initialName:
            recipientName == 'Nama penerima' ? '' : recipientName,
        initialPhone: phoneNumber,
        initialAddress:
            address == 'Alamat pengiriman' ? '' : address,
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      recipientName = result['name']!;
      phoneNumber = result['phone']!;
      address = result['address']!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9F3CF),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF4D665D),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        CheckoutAddress(
                          name: recipientName,
                          phone: phoneNumber,
                          address: address,
                          onEdit: showEditAddressSheet,
                        ),

                        const SizedBox(height: 4),

                        ...items.map(
                          (item) => CheckoutProductCard(
                            item: item,
                            formatRupiah: formatRupiah,
                          ),
                        ),

                        const SizedBox(height: 4),

                        ShippingSection(
                          options: shippingOptions,
                          selectedIndex: selectedShipping,
                          formatRupiah: formatRupiah,
                          onChanged: (index) {
                            setState(() {
                              selectedShipping = index;
                            });
                          },
                        ),

                        const SizedBox(height: 4),

                        PaymentSection(
                          options: paymentOptions,
                          selectedIndex: selectedPayment,
                          onChanged: (index) {
                            setState(() {
                              selectedPayment = index;
                            });
                          },
                        ),
                      ],
                    ),
            ),

            CheckoutSummary(
              totalItems: totalItems,
              subtotal: subtotal,
              shippingCost: shippingCost,
              total: total,
              formatRupiah: formatRupiah,
              onOrder: _buatPesanan,
              isLoading: _isLoading || items.isEmpty,
              isSubmitting: _submitting,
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

  Widget _buildHeader() {
    return Container(
      height: 27,
      color: Colors.white,
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 24,
              minHeight: 24,
            ),
            icon: const Icon(Icons.arrow_back, size: 20),
          ),
          const SizedBox(width: 4),
          Text(
            'Checkout',
            style: GoogleFonts.prompt(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1A2F35),
            ),
          ),
        ],
      ),
    );
  }
}
