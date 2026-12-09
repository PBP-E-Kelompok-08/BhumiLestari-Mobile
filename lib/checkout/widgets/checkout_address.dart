
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CheckoutAddress extends StatelessWidget {
  const CheckoutAddress({
    super.key,
    required this.name,
    required this.phone,
    required this.address,
    required this.onEdit,
  });

  final String name;
  final String phone;
  final String address;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 69,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 3, 17, 3),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 23,
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: Color(0xFF1A2F35),
                ),
                const SizedBox(width: 8),
                Text(
                  'Alamat Pengiriman',
                  style: GoogleFonts.bakbakOne(
                    fontSize: 14,
                    color: Colors.black,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onEdit,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 24,
                    height: 23,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 17,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.prompt(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            height: 17,
            child: Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
