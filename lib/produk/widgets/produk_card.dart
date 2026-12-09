import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/config/api_config.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/cart/services/cart_api.dart';

String formatRupiah(num angka) {
  final teks = angka.toInt().toString();
  var hasil = '';
  for (var i = 0; i < teks.length; i++) {
    if (i > 0 && (teks.length - i) % 3 == 0) {
      hasil += '.';
    }
    hasil += teks[i];
  }
  return 'Rp. $hasil';
}

class ProdukCard extends StatelessWidget {
  const ProdukCard({
    super.key,
    required this.produk,
    required this.role,
    required this.onDelete,
    this.onEdit,
    this.onReviewsClosed,
  });

  final Produk produk;
  final String role;
  final VoidCallback onDelete;
  final VoidCallback? onEdit;
  final Future<void> Function()? onReviewsClosed;

  Future<void> _openReviews(BuildContext context) async {
    final storeId = produk.seller?.id;
    final productId = produk.id?.trim();
    if (storeId == null ||
        storeId <= 0 ||
        productId == null ||
        productId.isEmpty) {
      showMessage(
        context,
        'Ulasan belum dapat dibuka karena data toko atau produk belum lengkap.',
      );
      return;
    }
    await Navigator.of(context)
        .pushNamed(AppRouteNames.productReviews, arguments: produk);
    if (context.mounted) await onReviewsClosed?.call();
  }

  String getImageUrl() {
    if (produk.imageUrl.startsWith('/')) {
      return Uri.parse(ApiConfig.baseUrl).origin + produk.imageUrl;
    }
    return produk.imageUrl;
  }

  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addToCart(BuildContext context) async {
  final productId = produk.id?.trim();

  if (productId == null || productId.isEmpty) {
    showMessage(context, 'Data produk tidak valid.');
    return;
  }

  final cartApi = CartApi();

  try {
    await cartApi.addToCart(
      productId: productId,
      quantity: 1,
    );

    if (!context.mounted) return;
    showMessage(context, 'Produk berhasil ditambahkan ke keranjang.');
  } catch (e) {
    if (!context.mounted) return;
    showMessage(context, cartApi.errorMessage(e));
  }
}

  Widget buildDiscount() {
    if (produk.discount <= 0) {
      return const SizedBox();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Diskon: ${produk.discount.toInt()}%',
        style: GoogleFonts.prompt(color: Colors.white, fontSize: 11),
      ),
    );
  }

  Widget buildStatus() {
    var statusText = '';
    var statusColor = Colors.grey;

    if (produk.status == 'verified' || produk.status == 'approved') {
      statusText = 'Terverifikasi';
      statusColor = Colors.green;
    } else if (produk.status == 'pending') {
      statusText = 'Menunggu Verifikasi';
      statusColor = Colors.orange;
    } else if (produk.status == 'rejected') {
      statusText = 'Ditolak';
      statusColor = Colors.red;
    } else if (produk.status == 'expired') {
      statusText = 'Kedaluwarsa';
    }

    if ((role != 'seller' && role != 'admin') || statusText == '') {
      return const SizedBox();
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: statusColor.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusText,
        style: GoogleFonts.prompt(
          color: statusColor.shade800,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget buildButton(
    String label,
    Color color,
    VoidCallback onPressed, {
    int flex = 2,
  }) {
    return Expanded(
      flex: flex,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: GoogleFonts.prompt(fontSize: 13),
          ),
        ),
      ),
    );
  }

  Widget buildButtons(BuildContext context) {
    final reviewButton = buildButton('Lihat Ulasan', AppColors.darkGreen, () {
      _openReviews(context);
    });

    if (role == 'seller') {
      return Row(
        children: [
          reviewButton,
          const SizedBox(width: 8),
          buildButton('Edit Produk', AppColors.lightGreen, () {
            if (onEdit != null) {
              onEdit!();
            } else {
              showMessage(context, 'Belum tersedia');
            }
          }),
          const SizedBox(width: 8),
          buildButton('Hapus Produk', AppColors.red, onDelete),
        ],
      );
    }

    if (role == 'admin') {
      return Row(
        children: [
          reviewButton,
          const SizedBox(width: 8),
          buildButton('Hapus Produk', AppColors.red, onDelete),
        ],
      );
    }

    return Row(
      children: [
        reviewButton,
        const SizedBox(width: 8),
        buildButton('+ Tambah ke Keranjang', AppColors.lightGreen, () {
          if (role == 'guest') {
            showMessage(context, 'Silakan login dulu');
          } else {
            _addToCart(context);
          }
        }, flex: 3),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    var reviewText = 'Belum ada ulasan';
    if (produk.reviewCount > 0) {
      reviewText = '★ ${produk.rating} · ${produk.reviewCount} ulasan';
    }

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.network(
                getImageUrl(),
                height: 140,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.image, size: 80);
                },
              ),
            ),
            const SizedBox(height: 10),
            Text(
              produk.name,
              style: GoogleFonts.prompt(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  formatRupiah(produk.finalPrice),
                  style: GoogleFonts.prompt(),
                ),
                const SizedBox(width: 8),
                buildDiscount(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              reviewText,
              style: GoogleFonts.prompt(fontSize: 12, color: Colors.black45),
            ),
            buildStatus(),
            const SizedBox(height: 10),
            buildButtons(context),
          ],
        ),
      ),
    );
  }
}
