import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CartQuantityControl extends StatelessWidget {
  const CartQuantityControl({
    super.key,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 26,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF4D665D)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          InkWell(
            onTap: quantity > 1 ? onDecrease : null,
            child: const Icon(Icons.remove, size: 14, color: Colors.black),
          ),
          Text(
            '$quantity',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          InkWell(
            onTap: onIncrease,
            child: const Icon(Icons.add, size: 14, color: Colors.black),
          ),
        ],
      ),
    );
  }
}
