import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

const Color bgColor = Color(0xFFE9F3CF);
const Color primaryColor = Color(0xFF4D665D);
const Color creamColor = Color(0xFFFBF8EB);
const Color dividerColor = Color(0xFFE6E3D6);
const Color imagePlaceholderColor = Color(0xFFF1F1F1);
const Color shippingSelectedColor = Color(0xFF67877C);
const Color shippingCardColor = Color(0xFFEBEEF6);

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

class _ShippingOption {
  const _ShippingOption({
    required this.name,
    required this.estimate,
    required this.price,
    required this.icon,
  });

  final String name;
  final String estimate;
  final int price;
  final IconData icon;
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  // Dummy data
  final String recipientName = 'Nama penerima';
  final String address = 'Alamat pengiriman';

  final List<CheckoutItem> items = const [
    CheckoutItem(
      storeName: 'Nama Toko',
      name: 'Toples Kaca Bamboo Series',
      variation: 'Variations: Standar',
      price: 18000,
      quantity: 2,
    ),
    CheckoutItem(
      storeName: 'Nama Toko',
      name: 'Tote Bag Plain Series',
      variation: 'Variations: Standar',
      price: 27000,
      quantity: 1,
    ),
  ];

  final List<_ShippingOption> shippingOptions = const [
    _ShippingOption(
      name: 'Reguler',
      estimate: 'Estimasi 3–4 hari',
      price: 7000,
      icon: Icons.local_shipping,
    ),
    _ShippingOption(
      name: 'Kargo',
      estimate: 'Estimasi 5–7 hari',
      price: 15000,
      icon: Icons.inventory_2_outlined,
    ),
    _ShippingOption(
      name: 'Express',
      estimate: 'Estimasi 1–2 hari',
      price: 20000,
      icon: Icons.bolt,
    ),
    _ShippingOption(
      name: 'Same Day',
      estimate: 'Sampai di hari yang sama',
      price: 30000,
      icon: Icons.delivery_dining,
    ),
  ];

  int selectedShipping = 0;

  int get totalItems =>
      items.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal =>
      items.fold(0, (sum, item) => sum + item.price * item.quantity);

  int get shippingCost => shippingOptions[selectedShipping].price;

  int get total => subtotal + shippingCost;

  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp. $formatted';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                children: [
                  _buildAddressSection(),
                  const SizedBox(height: 4),
                  for (final item in items) ...[
                    _buildProductCard(item),
                    const SizedBox(height: 4),
                  ],
                  _buildShippingSection(),
                ],
              ),
            ),
            _buildSummary(),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavigationBar(
        role: AppUserRole.buyer,
        // Ganti kalau sudah ada route khusus checkout
        currentRoute: AppRouteNames.cart,
      ),
    );
  }

  // Header
  Widget _buildHeader() {
    return Container(
      height: 27,
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.maybePop(context),
            child: const Icon(
              Icons.arrow_back,
              size: 20,
              color: Color(0xFF404040),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Checkout',
            style: GoogleFonts.prompt(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.5,
              color: const Color(0xFF1A2F35),
            ),
          ),
        ],
      ),
    );
  }

  // Alamat Pengiriman
  Widget _buildAddressSection() {
    return Container(
      height: 69,
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(left: 17, right: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Alamat Pengiriman',
                  style: GoogleFonts.bakbakOne(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 20 / 14,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  recipientName,
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                    color: Colors.black,
                  ),
                ),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    height: 16 / 12,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            size: 24,
            color: Color(0xFF404040),
          ),
        ],
      ),
    );
  }

  // Product Card
  Widget _buildProductCard(CheckoutItem item) {
    return Container(
      height: 110,
      width: double.infinity,
      color: Colors.white,
      child: Column(
        children: [
          SizedBox(
            height: 31,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 15),
                child: Text(
                  item.storeName,
                  style: GoogleFonts.prompt(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Divider(height: 1, thickness: 1, color: dividerColor),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 21,
                right: 20,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 75,
                    height: 65,
                    color: imagePlaceholderColor,
                    child: const Icon(
                      Icons.image_outlined,
                      color: primaryColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 21),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.prompt(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 1.5,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          item.variation,
                          style: GoogleFonts.prompt(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            height: 17 / 11,
                            color: const Color(0xFF1F2D2A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatRupiah(item.price),
                                style: GoogleFonts.prompt(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  height: 1.5,
                                  color: const Color(0xFF030303),
                                ),
                              ),
                            ),  
                            Text(
                              'x${item.quantity}',
                              style: GoogleFonts.prompt(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                height: 17 / 11,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Opsi pengiriman
  Widget _buildShippingSection() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(left: 17, right: 14, top: 6, bottom: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Opsi Pengiriman',
            style: GoogleFonts.bakbakOne(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 20 / 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < shippingOptions.length; i++) ...[
            _buildShippingCard(i),
            const SizedBox(height: 7),
          ],
        ],
      ),
    );
  }

  Widget _buildShippingCard(int index) {
    final option = shippingOptions[index];
    final isSelected = index == selectedShipping;
    final textColor = isSelected ? Colors.white : Colors.black;

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => selectedShipping = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? shippingSelectedColor : shippingCardColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 27,
              child: Icon(option.icon, size: 24, color: textColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.name,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w500 : FontWeight.w400,
                      height: 1.2,
                      color: textColor,
                    ),
                  ),
                  Text(
                    option.estimate,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatRupiah(option.price),
              style: GoogleFonts.prompt(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Ringkasan belanja
  Widget _buildSummary() {
    return Container(
      width: double.infinity,
      color: creamColor,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Ringkasan Belanja',
                  style: GoogleFonts.bakbakOne(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 20 / 14,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 2),
                _summaryRow(
                  'Total harga ($totalItems Barang):',
                  formatRupiah(subtotal),
                  labelWeight: FontWeight.w500,
                  valueWeight: FontWeight.w400,
                ),
                _summaryRow(
                  'Total ongkir:',
                  formatRupiah(shippingCost),
                  labelWeight: FontWeight.w500,
                  valueWeight: FontWeight.w400,
                ),
                _summaryRow(
                  'Total:',
                  formatRupiah(total),
                  labelWeight: FontWeight.w600,
                  valueWeight: FontWeight.w600,
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            height: 32,
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pesanan akan dihubungkan ke API.'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: primaryColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'BUAT PESANAN',
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    required FontWeight labelWeight,
    required FontWeight valueWeight,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 134,
          child: Text(
            label,
            style: GoogleFonts.prompt(
              fontSize: 11,
              fontWeight: labelWeight,
              height: 17 / 11,
              color: Colors.black,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.prompt(
            fontSize: 11,
            fontWeight: valueWeight,
            height: 17 / 11,
            color: const Color(0xFF030303),
          ),
        ),
      ],
    );
  }
}