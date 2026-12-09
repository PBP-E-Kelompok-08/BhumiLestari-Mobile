import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/cart/models/cart_item.dart';
import 'package:bhumilestari_mobile/cart/widgets/cart_quantity_control.dart';

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.onSelectionChanged,
    required this.onDecrease,
    required this.onIncrease,
    required this.formatRupiah,
  });

  final CartItem item;
  final ValueChanged<bool?> onSelectionChanged;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final String Function(int) formatRupiah;

  Widget _checkbox() {
    return SizedBox(
      width: 20,
      height: 20,
      child: Checkbox(
        value: item.isSelected,
        onChanged: onSelectionChanged,
        activeColor: const Color(0xFF402819),
        checkColor: Colors.white,
        side: const BorderSide(color: Color(0xFF402819)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 154,
      margin: const EdgeInsets.only(bottom: 4),
      color: Colors.white,
      child: Column(
        children: [
          SizedBox(
            height: 39,
            child: Padding(
              padding: const EdgeInsets.only(left: 37),
              child: Row(
                children: [
                  _checkbox(),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.storeName,
                      style: GoogleFonts.prompt(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Divider(
            height: 1,
            thickness: 0.7,
            color: Color(0xFFE6E3D6),
          ),

          const SizedBox(height: 17),

          SizedBox(
            height: 75,
            child: Padding(
              padding: const EdgeInsets.only(left: 37, right: 42),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _checkbox(),
                  const SizedBox(width: 11),

                  SizedBox(
                    width: 70,
                    height: 70,
                    child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                        ? Image.network(
                            item.imageUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.image_outlined),
                          )
                        : const Icon(Icons.image_outlined),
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
                          style: GoogleFonts.prompt(fontSize: 12),
                        ),
                        Text(
                          item.variation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.prompt(fontSize: 11),
                        ),
                        const Spacer(),
                        Text(
                          formatRupiah(item.price),
                          maxLines: 1,
                          style: GoogleFonts.prompt(fontSize: 14),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Align(
                    alignment: Alignment.bottomCenter,
                    child: CartQuantityControl(
                      quantity: item.quantity,
                      onDecrease: onDecrease,
                      onIncrease: onIncrease,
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
}
