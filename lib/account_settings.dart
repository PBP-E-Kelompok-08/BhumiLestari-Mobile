import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class PengaturanAkunPage extends StatelessWidget {
  const PengaturanAkunPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
  });

  final AppUserRole role;
  final String profileLabel;

  bool get isSeller => role == AppUserRole.seller;

  Widget buildTitle(String text) {
    return Text(
      text,
      style: GoogleFonts.changa(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.textDark,
      ),
    );
  }

  Widget buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.changa(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget buildField(String value, {bool isPassword = false}) {
    return TextFormField(
      initialValue: isPassword ? null : value,
      obscureText: isPassword,
      style: GoogleFonts.prompt(fontSize: 12),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.grey.shade200,
        border: InputBorder.none,
        hintText: isPassword ? '**********' : null,
        hintStyle: GoogleFonts.prompt(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
      ),
    );
  }

  Widget buildLabeledField(
    String label,
    String value, {
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel(label),
        buildField(value, isPassword: isPassword),
      ],
    );
  }

  Widget buildButton(String label, Color color, Color textColor) {
    return ElevatedButton(
      onPressed: () {},
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
      ),
      child: Text(label, style: GoogleFonts.prompt(fontSize: 12)),
    );
  }

  Widget buildLogo() {
    return Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Colors.grey.shade300,
          child: Icon(Icons.person, size: 40, color: Colors.grey.shade600),
        ),
        const SizedBox(width: 16),
        buildButton(
          '+ Ganti Logo Toko',
          AppColors.lightGreen,
          AppColors.textDark,
        ),
      ],
    );
  }

  Widget buildBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      color: Colors.grey.shade200,
      child: Text(text, style: GoogleFonts.prompt(fontSize: 12)),
    );
  }

  Widget buildPayment() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel('Pembayaran'),
        Row(
          children: [
            Expanded(child: buildBox('Bank Mandiri')),
            const SizedBox(width: 8),
            Expanded(child: buildBox('**** **** **** 32')),
          ],
        ),
        const SizedBox(height: 12),
        buildButton(
          '+ Tambah Metode Pembayaran',
          AppColors.forestGreen,
          Colors.white,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNavigationBar(
        role: role,
        currentRoute: AppRouteNames.profile,
        profileLabel: profileLabel,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          children: [
            buildTitle('Pengaturan Akun'),
            const SizedBox(height: 16),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTitle(isSeller ? 'Informasi Toko' : 'Informasi Akun'),
                  if (isSeller) ...[const SizedBox(height: 12), buildLogo()],
                  buildLabeledField(
                    isSeller ? 'Nama Toko' : 'Nama',
                    'EcoFriendly',
                  ),
                  buildLabeledField('Email Akun', 'ecofriendly@gmail.com'),
                  buildLabeledField('Nomor Telepon', '0819-2349-1234'),
                  if (isSeller)
                    buildLabeledField(
                      'Alamat Toko',
                      'Jl. Seruni No. 21, Depok, Jawa Barat 16132',
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Ganti Password',
                    style: GoogleFonts.changa(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                  buildLabeledField('Password Lama', '', isPassword: true),
                  buildLabeledField('Password Baru', '', isPassword: true),
                  buildLabeledField(
                    'Konfirmasi Password Baru',
                    '',
                    isPassword: true,
                  ),
                  const SizedBox(height: 16),
                  buildButton(
                    'Perbarui Info Akun',
                    AppColors.forestGreen,
                    Colors.white,
                  ),
                  if (isSeller) ...[const SizedBox(height: 24), buildPayment()],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
