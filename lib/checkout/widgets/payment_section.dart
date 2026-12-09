import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/checkout/models/payment_option.dart';

class PaymentSection extends StatelessWidget {
  const PaymentSection({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<PaymentOption> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(17, 4, 17, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Metode Pembayaran',
            style: GoogleFonts.bakbakOne(
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 5),

          ...List.generate(options.length, (index) {
            return Column(
              children: [
                InkWell(
                  onTap: () => onChanged(index),
                  child: SizedBox(
                    height: 42,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            options[index].name,
                            style: GoogleFonts.prompt(
                              fontSize: 12,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        Icon(
                          selectedIndex == index
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 19,
                          color: const Color(0xFF4D665D),
                        ),
                      ],
                    ),
                  ),
                ),

                if (index != options.length - 1)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFE6E3D6),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
