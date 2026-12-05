import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class LaporanPage extends StatelessWidget {
  const LaporanPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
  });

  final AppUserRole role;
  final String profileLabel;

  Widget kartu(String judul, String isi) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: GoogleFonts.prompt(fontSize: 16)),
          const SizedBox(height: 8),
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

  Widget terlaris(String judul) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: GoogleFonts.changa(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text('Tas Kain Neo Series', style: GoogleFonts.prompt(fontSize: 14)),
          Text(
            '35 buah - Rp. 450.340',
            style: GoogleFonts.prompt(fontSize: 13),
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
        currentRoute: AppRouteNames.home, //Nanti ini tolong ganti ya
        profileLabel: profileLabel,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Laporan dan Analisis Penjualan',
              style: GoogleFonts.changa(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            Container(
              color: AppColors.darkGreen,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pilih rentang waktu',
                    style: GoogleFonts.prompt(
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                ],
              ),
            ),

            kartu('Total Pendapatan', 'Rp. 15.003.431'),
            kartu('Rata-rata pesanan', 'Rp. 139.783'),
            kartu('Pertumbuhan', '+ 9%'),
            terlaris('Produk Terlaris #1'),
            terlaris('Produk Terlaris #2'),
            terlaris('Produk Terlaris #3'),
          ],
        ),
      ),
    );
  }
}
