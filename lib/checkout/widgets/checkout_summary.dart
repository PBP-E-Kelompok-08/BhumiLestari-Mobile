import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CheckoutSummary extends StatelessWidget {
  const CheckoutSummary({
    super.key,
    required this.totalItems,
    required this.subtotal,
    required this.shippingCost,
    required this.total,
    required this.formatRupiah,
    required this.onOrder,
    required this.isLoading,
    required this.isSubmitting,
  });

  final int totalItems;
  final int subtotal;
  final int shippingCost;
  final int total;
  final String Function(int) formatRupiah;
  final VoidCallback onOrder;
  final bool isLoading;
  final bool isSubmitting;

  Widget _row(String label, String value, {bool bold = false}) {
    return SizedBox(
      height: 17,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.prompt(
                fontSize: 11,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.prompt(
              fontSize: 11,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 79,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 3, 18, 4),
      color: const Color(0xFFFBF8EB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ringkasan Belanja', style: GoogleFonts.bakbakOne(fontSize: 14)),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _row(
                        'Total harga ($totalItems Barang)',
                        formatRupiah(subtotal),
                      ),
                      _row('Total ongkir:', formatRupiah(shippingCost)),
                      _row('Total:', formatRupiah(total), bold: true),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 111,
                  height: 28,
                  child: ElevatedButton(
                    onPressed: isLoading || isSubmitting ? null : onOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4D665D),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'BUAT PESANAN',
                            style: GoogleFonts.inter(
                              fontSize: 8,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
