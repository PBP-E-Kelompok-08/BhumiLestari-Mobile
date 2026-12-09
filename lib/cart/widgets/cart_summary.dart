import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CartSummary extends StatelessWidget {
  const CartSummary({
    super.key,
    required this.total,
    required this.isAllSelected,
    required this.selectedCount,
    required this.formatRupiah,
    required this.onToggleAll,
    required this.onCheckout,
  });

  final int total;
  final bool isAllSelected;
  final int selectedCount;
  final String Function(int) formatRupiah;
  final ValueChanged<bool?> onToggleAll;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    const creamColor = Color(0xFFFBF8EB);
    const primaryColor = Color(0xFF4D665D);
    const brownColor = Color(0xFF402819);

    return Container(
      height: 47,
      width: double.infinity,
      color: creamColor,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: isAllSelected,
              onChanged: onToggleAll,
              activeColor: primaryColor,
              checkColor: Colors.white,
              side: const BorderSide(color: brownColor, width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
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
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
            mainAxisSize: MainAxisSize.min,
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
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            height: 32,
            child: ElevatedButton(
              onPressed: selectedCount == 0 ? null : onCheckout,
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