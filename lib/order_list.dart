import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

//Nanti pas detail ditap, tampilin pop up (bentuknya gimana ada di Figma yak)
class PesananPage extends StatelessWidget {
  const PesananPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
  });

  final AppUserRole role;
  final String profileLabel;

  Widget ringkasan(String judul, String isi) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: GoogleFonts.prompt(fontSize: 14)),
          const SizedBox(height: 6),
          Text(
            isi,
            style: GoogleFonts.prompt(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget pesanan(
    BuildContext context,
    String nomor,
    String status,
    Color warna,
  ) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'No. Pesanan $nomor',
                style: GoogleFonts.prompt(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: warna,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(status, style: GoogleFonts.prompt(fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Anisa Rahman - Tas Kain (2)',
            style: GoogleFonts.prompt(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total : Rp. 48.000',
            style: GoogleFonts.prompt(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text('27 September 2026', style: GoogleFonts.prompt(fontSize: 12)),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {},
              child: Text(
                'Lihat Detail',
                style: GoogleFonts.prompt(fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNavigationBar(
        role: role,
        currentRoute: AppRouteNames.home, // ganti sesuai routingan
        profileLabel: profileLabel,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Transaksi dan Pesanan',
              style: GoogleFonts.changa(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            ringkasan('Pesanan Baru', '13'),
            ringkasan('Pesanan Dikirim', '5'),
            ringkasan('Pesanan Selesai Bulan Ini', '47'),

            Container(
              color: const Color(0xFF3F5B4A),
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter Berdasarkan Status',
                    style: GoogleFonts.prompt(
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                ],
              ),
            ),

            pesanan(context, '#1016', 'Baru', const Color(0xFFFFC83D)),
            pesanan(context, '#1015', 'Dikirim', const Color(0xFFA3B36B)),
            pesanan(context, '#1014', 'Selesai', Colors.grey.shade300),
          ],
        ),
      ),
    );
  }
}
