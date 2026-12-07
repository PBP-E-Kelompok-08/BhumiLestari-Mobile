import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

const Color bgColor = Color(0xFFE9F3CF);
const Color primaryColor = Color(0xFF4D665D);
const Color creamColor = Color(0xFFFBF8EB);
const Color brownColor = Color(0xFF402819);
const Color dividerColor = Color(0xFFE6E3D6);

class CartItem {
  CartItem({
    required this.storeName,
    required this.name,
    required this.variation,
    required this.price,
    this.quantity = 1,
    this.isSelected = true,
  });

  final String storeName;
  final String name;
  final String variation;
  final int price;
  int quantity;
  bool isSelected;
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  // Dummy data
  final List<CartItem> items = [
    CartItem(
      storeName: 'Nama Toko',
      name: 'Toples Kaca Bamboo Series',
      variation: 'Variations: Standar',
      price: 18000,
    ),
    CartItem(
      storeName: 'Nama Toko',
      name: 'Tote Bag Plain Series',
      variation: 'Variations: Standar',
      price: 27000,
    ),
  ];

  int get total => items
      .where((item) => item.isSelected)
      .fold(0, (sum, item) => sum + item.price * item.quantity);

  int get selectedCount =>
      items.where((item) => item.isSelected).length;

  bool get isAllSelected =>
      items.isNotEmpty && items.every((item) => item.isSelected);

  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp. $formatted';
  }

  void toggleAll(bool? value) {
    setState(() {
      for (final item in items) {
        item.isSelected = value ?? false;
      }
    });
  }

  void toggleItem(CartItem item, bool? value) {
    setState(() {
      item.isSelected = value ?? false;
    });
  }

  void changeQuantity(CartItem item, int amount) {
    setState(() {
      if (item.quantity + amount >= 1) {
        item.quantity += amount;
      }
    });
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
                padding: const EdgeInsets.only(top: 5, bottom: 8),
                children: [
                  for (final item in items) ...[
                    _buildCartCard(item),
                    const SizedBox(height: 4),
                  ],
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

  // Header mengikuti area atas desain Figma.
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
            child:
              const Icon(
                Icons.arrow_back,
                size: 20,
                color: Color(0xFF404040),
              ),
          ),
          const SizedBox(width: 8),
          Text(
            'Keranjang',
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

  // Kartu produk berukuran 366 x 154.
  Widget _buildCartCard(CartItem item) {
    return Center(
      child: Container(
        width: double.infinity,
        height: 154,
        decoration: BoxDecoration(
          color: creamColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 46,
              child: Row(
                children: [
                  const SizedBox(width: 9),
                  _buildCheckbox(
                    value: item.isSelected,
                    onChanged: (value) => toggleItem(item, value),
                    selectedColor: brownColor,
                  ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.storefront_outlined,
                    size: 19,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.storeName,
                      style: GoogleFonts.prompt(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 23,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 15),
                ],
              ),
            ),

            const Divider(
              height: 1,
              thickness: 1,
              color: dividerColor,
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 9,
                  right: 19,
                  top: 10,
                  bottom: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCheckbox(
                      value: item.isSelected,
                      onChanged: (value) => toggleItem(item, value),
                      selectedColor: brownColor,
                    ),

                    const SizedBox(width: 11),

                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Icon(
                        Icons.image_outlined,
                        color: primaryColor,
                        size: 32,
                      ),
                    ),

                    const SizedBox(width: 11),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.prompt(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),

                          Text(
                            item.variation,
                            style: GoogleFonts.prompt(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: const Color(0xFF1F2D2A),
                            ),
                          ),

                          const Spacer(),

                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  formatRupiah(item.price),
                                  style: GoogleFonts.prompt(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF030303),
                                  ),
                                ),
                              ),
                              _buildQuantityControl(item),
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
      ),
    );
  }

  Widget _buildCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    required Color selectedColor,
  }) {
    return SizedBox(
      width: 20,
      height: 20,
      child: Checkbox(
        value: value,
        onChanged: onChanged,
        activeColor: primaryColor,
        checkColor: Colors.white,
        side: const BorderSide(
          color: brownColor,
          width: 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildQuantityControl(CartItem item) {
    return Container(
      width: 100,
      height: 26,
      decoration: BoxDecoration(
        border: Border.all(color: primaryColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          InkWell(
            onTap: item.quantity > 1
                ? () => changeQuantity(item, -1)
                : null,
            child: const Icon(
              Icons.remove,
              size: 14,
              color: Colors.black,
            ),
          ),

          Text(
            '${item.quantity}',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),

          InkWell(
            onTap: () => changeQuantity(item, 1),
            child: const Icon(
              Icons.add,
              size: 14,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  // Ringkasan mengikuti area y = 776, tinggi 47 px.
  Widget _buildSummary() {
    return Container(
      height: 47,
      width: double.infinity,
      color: creamColor,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _buildCheckbox(
            value: isAllSelected,
            onChanged: toggleAll,
            selectedColor: brownColor,
          ),

          const SizedBox(width: 7),

          Text(
            'Pilih Semua',
            style: GoogleFonts.prompt(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),

          const Spacer(),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Total: ',
                style: GoogleFonts.prompt(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,

                  color: Colors.black,
                ),
              ),
              Text(
                formatRupiah(total),
                style: GoogleFonts.prompt(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Colors.black,
                ),
              ),
            ],
          ),

          const SizedBox(width: 10),

          SizedBox(
            width: 90,
            height: 32,
            child: ElevatedButton(
              onPressed: selectedCount == 0
                  ? null
                  : () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Checkout.',
                          ),
                        ),
                      );
                    },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: primaryColor,
                disabledBackgroundColor: Colors.grey,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'CHECKOUT',
                style: GoogleFonts.inter(
                  fontSize: 10,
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
}
