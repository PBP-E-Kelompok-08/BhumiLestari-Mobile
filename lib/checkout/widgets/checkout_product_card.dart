import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/checkout/models/checkout_item.dart';

class CheckoutProductCard extends StatelessWidget {
  const CheckoutProductCard({
    super.key,
    required this.item,
    required this.formatRupiah,
  });

  final CheckoutItem item;
  final String Function(int) formatRupiah;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 110,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.fromLTRB(15, 3, 15, 5),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 25,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.storeName,
                style: GoogleFonts.prompt(fontSize: 14),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE6E3D6)),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 78,
                  height: 69,
                  color: const Color(0xFFF1F1F1),
                  child: const Icon(Icons.image_outlined, color: Colors.grey),
                ),
                const SizedBox(width: 21),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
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
                        style: GoogleFonts.prompt(
                          fontSize: 11,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRupiah(item.price),
                        style: GoogleFonts.prompt(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Text(
                  'x${item.quantity}',
                  style: GoogleFonts.prompt(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
