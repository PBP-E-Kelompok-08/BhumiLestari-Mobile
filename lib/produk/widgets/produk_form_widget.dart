import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http_parser/http_parser.dart';

const Map<String, String> daftarKategori = {
  'clothing': 'Pakaian',
  'daily_supplies': 'Perlengkapan Sehari-hari',
  'home_kitchen': 'Home & Kitchen',
  'furniture': 'Furniture',
  'beauty_care': 'Beauty & Care',
};

MediaType tipeFile(String nama) {
  final ext = nama.split('.').last.toLowerCase();
  if (ext == 'pdf') return MediaType('application', 'pdf');
  if (ext == 'png') return MediaType('image', 'png');
  return MediaType('image', 'jpeg');
}

Widget formLabel(String teks) {
  return Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      teks,
      style: GoogleFonts.changa(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF2F4538),
      ),
    ),
  );
}

InputDecoration formDekorasi(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.prompt(fontSize: 12, color: Colors.black45),
    filled: true,
    fillColor: Colors.white,
    border: InputBorder.none,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );
}

class FileButton extends StatelessWidget {
  final IconData icon;
  final String teks;
  final VoidCallback onPressed;

  const FileButton({
    super.key,
    required this.icon,
    required this.teks,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(14),
        shape: const RoundedRectangleBorder(),
        side: BorderSide.none,
      ),
      icon: Icon(icon, size: 18),
      label: Text(
        teks,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.prompt(fontSize: 12),
      ),
    );
  }
}
