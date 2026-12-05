import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class RingkasanPage extends StatelessWidget {
  const RingkasanPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
  });

  final AppUserRole role;
  final String profileLabel;

  static const _namaToko = 'Toko Eco Friendly';
  static const _jumlahProduk = '45';
  static const _jumlahPesanan = '10';
  static const _pendapatan = 'Rp. 12.003.375';

  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _tinggi = [65.0, 45.0, 15.0, 35.0, 50.0, 90.0, 55.0];
  static const _hariTerbaik = 5;

  static const _produkFavorit = [
    ['Pasta gigi singak', '92 terjual'],
    ['Sedotan bambu', '90 terjual'],
    ['Sabun batang alami', '65 terjual'],
  ];

  static const _barColor = Color(0xFFA39284);

  Widget buildTitle(String text, {double size = 14}) {
    return Text(
      text,
      style: GoogleFonts.changa(
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: AppColors.textDark,
      ),
    );
  }

  Widget buildCard(Widget child) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }

  Widget buildSummary(String label, String value, {double valueSize = 24}) {
    return buildCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.prompt(fontSize: 16, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.prompt(
              fontSize: valueSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBars() {
    const maxHeight = 90.0;
    final bars = <Widget>[];

    for (var i = 0; i < _tinggi.length; i++) {
      final isBest = i == _hariTerbaik;
      bars.add(
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (isBest)
                Text('Rp 2,1 jt', style: GoogleFonts.prompt(fontSize: 8)),
              Container(
                width: 22,
                height: _tinggi[i] / 100 * maxHeight,
                color: isBest ? AppColors.orange : _barColor,
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 110,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: Colors.black),
            bottom: BorderSide(color: Colors.black),
          ),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: bars),
      ),
    );
  }

  Widget buildDayLabels() {
    final labels = <Widget>[];
    for (final hari in _hari) {
      labels.add(
        Expanded(
          child: Text(
            hari,
            textAlign: TextAlign.center,
            style: GoogleFonts.prompt(fontSize: 9),
          ),
        ),
      );
    }
    return Row(children: labels);
  }

  Widget buildChart() {
    return buildCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildTitle('Penjualan Seminggu Terakhir', size: 12),
          const SizedBox(height: 12),
          buildBars(),
          const SizedBox(height: 4),
          buildDayLabels(),
        ],
      ),
    );
  }

  Widget buildFavorites() {
    final rows = <Widget>[];
    for (var i = 0; i < _produkFavorit.length; i++) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${i + 1}. ${_produkFavorit[i][0]}',
                  style: GoogleFonts.prompt(fontSize: 12),
                ),
              ),
              Text(
                _produkFavorit[i][1],
                style: GoogleFonts.prompt(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return buildCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [buildTitle('Produk Terfavorit'), ...rows],
      ),
    );
  }

  Widget buildRating() {
    return buildCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildTitle('Rating Toko'),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(Icons.star, size: 36, color: Colors.amber),
              Icon(Icons.star, size: 36, color: Colors.amber),
              Icon(Icons.star, size: 36, color: Colors.amber),
              Icon(Icons.star, size: 36, color: Colors.amber),
              Icon(Icons.star_half, size: 36, color: Colors.amber),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '4.2/5',
                style: GoogleFonts.prompt(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '1510 ulasan',
                style: GoogleFonts.prompt(fontSize: 11, color: Colors.black45),
              ),
            ],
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
        currentRoute: AppRouteNames.home,
        profileLabel: profileLabel,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          children: [
            buildTitle('Selamat datang, $_namaToko!', size: 16),
            const SizedBox(height: 14),
            buildSummary('Jumlah Produk', _jumlahProduk),
            const SizedBox(height: 12),
            buildSummary('Jumlah Pesanan', _jumlahPesanan),
            const SizedBox(height: 12),
            buildSummary('Pendapatan Bulan ini', _pendapatan, valueSize: 20),
            const SizedBox(height: 12),
            buildChart(),
            const SizedBox(height: 12),
            buildFavorites(),
            const SizedBox(height: 12),
            buildRating(),
          ],
        ),
      ),
    );
  }
}
