import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CartHeader extends StatelessWidget {
  const CartHeader({super.key});

  @override
  Widget build(BuildContext context) {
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
}
