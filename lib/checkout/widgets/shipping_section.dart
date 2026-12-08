import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/checkout/models/shipping_option.dart';

class ShippingSection extends StatelessWidget {
  const ShippingSection({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    required this.formatRupiah,
  });

  final List<ShippingOption> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String Function(int) formatRupiah;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(17, 4, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Opsi Pengiriman',
            style: GoogleFonts.bakbakOne(fontSize: 14),
          ),
          const SizedBox(height: 8),

          ...List.generate(options.length, (index) {
            final option = options[index];
            final selected = selectedIndex == index;

            return InkWell(
              onTap: () => onChanged(index),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 43,
                margin: EdgeInsets.only(
                  bottom: index == options.length - 1 ? 0 : 4,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF67877C)
                      : const Color(0xFFEBEEF6),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      option.icon,
                      size: 24,
                      color: selected ? Colors.white : Colors.black,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option.name,
                            style: GoogleFonts.prompt(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: selected ? Colors.white : Colors.black,
                            ),
                          ),
                          Text(
                            option.estimate,
                            style: GoogleFonts.prompt(
                              fontSize: 10,
                              color: selected ? Colors.white : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatRupiah(option.price),
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: selected ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 19,
                      color: selected ? Colors.white : Colors.black,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
