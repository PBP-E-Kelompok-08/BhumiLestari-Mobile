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

class PaymentOption {
  final String name;
  final String value;

  PaymentOption({required this.name, required this.value});
}

class _CheckoutPageState extends State<CheckoutPage> {
  // Dummy data
  String recipientName = 'Nama penerima';
  String phoneNumber = '';
  String address = 'Alamat pengiriman';
  int selectedPayment = 0;

  final List<PaymentOption> paymentOptions = [
    PaymentOption(name: 'E-Wallet', value: 'ewallet'),
    PaymentOption(name: 'QRIS', value: 'qris'),
    PaymentOption(name: 'Transfer Bank', value: 'transfer'),
    PaymentOption(name: 'Cash On Delivery', value: 'cod'),
  ];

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

  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);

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
                  const SizedBox(height: 4),
                  _buildPaymentSection(),
                ],
              ),
            ),
            _buildSummary(),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavigationBar(
        role: AppUserRole.buyer,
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
    final phoneText =
        phoneNumber.isNotEmpty && phoneNumber != 'Nomor telepon'
            ? ' ($phoneNumber)'
            : '';

    return InkWell(
      onTap: showEditAddressSheet,
      child: Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 6,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: const Color(0xFF4A4A4A),
                      ),
                      children: [
                        const TextSpan(
                          text: 'Penerima : ',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: recipientName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextSpan(
                          text: phoneText,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    address,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.prompt(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                      color: const Color(0xFF4A4A4A),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_outlined,
              size: 18,
              color: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  // form recipient address
  void showEditAddressSheet() {
    final nameCtrl = TextEditingController(
      text: recipientName == 'Nama penerima' ? '' : recipientName,
    );
    final phoneCtrl = TextEditingController(
      text: phoneNumber == 'Nomor telepon' ? '' : phoneNumber,
    );
    final addressCtrl = TextEditingController(
      text: address == 'Alamat pengiriman' ? '' : address,
    );
    String? errorMessage;

    Widget buildField(
      String label,
      TextEditingController ctrl, {
      int maxLines = 1,
      TextInputType? keyboardType,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.prompt(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF4A4A4A),
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: ctrl,
              maxLines: maxLines,
              keyboardType: keyboardType,
              style: GoogleFonts.prompt(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: primaryColor,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: creamColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alamat Pengiriman',
                style: GoogleFonts.prompt(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 10),
              buildField('Nama penerima', nameCtrl),
              buildField(
                'Nomor telepon',
                phoneCtrl,
                keyboardType: TextInputType.phone,
              ),
              buildField('Alamat lengkap', addressCtrl, maxLines: 2),
              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    errorMessage!,
                    style: GoogleFonts.prompt(
                      fontSize: 12,
                      color: const Color(0xFFA93226),
                    ),
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(76, 32),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFC94A4A)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Batal',
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: const Color(0xFFC94A4A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final phone = phoneCtrl.text.trim();
                      final addr = addressCtrl.text.trim();

                      if (name.isEmpty || phone.isEmpty || addr.isEmpty) {
                        setModalState(() {
                          errorMessage = 'Semua kolom wajib diisi.';
                        });
                        return;
                      }

                      setState(() {
                        recipientName = name;
                        phoneNumber = phone;
                        address = addr;
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(80, 32),
                      backgroundColor: primaryColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Simpan',
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
              padding: const EdgeInsets.only(left: 21, right: 20),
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
                      fontWeight: isSelected
                          ? FontWeight.w500
                          : FontWeight.w400,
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

  // Opsi pembayaran
  Widget _buildPaymentSection() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(left: 17, right: 14, top: 6, bottom: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Metode Pembayaran',
            style: GoogleFonts.bakbakOne(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 20 / 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < paymentOptions.length; i++) ...[
            _buildPaymentCard(i),
            const SizedBox(height: 7),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentCard(int index) {
    final option = paymentOptions[index];
    final isSelected = index == selectedPayment;
    final textColor = isSelected ? Colors.white : Colors.black;

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => selectedPayment = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? shippingSelectedColor : shippingCardColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option.name,
                style: GoogleFonts.notoSansKannada(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                  height: 1.2,
                  color: textColor,
                ),
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: textColor,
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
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
                if (address.trim().isEmpty ||
                    address == 'Alamat pengiriman' ||
                    recipientName.trim().isEmpty ||
                    recipientName == 'Nama penerima' ||
                    phoneNumber.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Alamat belum lengkap.',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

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
