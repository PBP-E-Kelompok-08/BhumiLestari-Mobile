# Reviews mobile — tahap baca

Halaman daftar terhubung ke `GET /api/v1/reviews/toko/<store_id>/`.
Mendukung guest/token, filter rating, urutan, filter produk opsional,
pagination, refresh, foto sesuai izin server, dan balasan seller.

Integrasi dari detail produk atau halaman toko:

```dart
Navigator.pushNamed(
  context,
  AppRouteNames.storeReviews,
  arguments: StoreReviewsArguments(
    storeId: sellerId, // ID SellerProfile dari API, bukan ID User.
    productId: productId, // UUID produk; hilangkan untuk seluruh ulasan toko.
  ),
);
```

Import `navigation/app_route_names.dart` dan
`reviews/screens/store_reviews_page.dart` melalui package aplikasi.
Route `/reviews/store` memerlukan argumen; tidak ada toko contoh bawaan.
Halaman belum dipasang ke placeholder Produk. Pemilik modul Produk dapat
memasang pemanggilan di atas pada tombol **Lihat Ulasan Lain**.

Ringkasan rating dari backend selalu untuk seluruh toko. Daftar ulasan
dapat difilter per produk sehingga kedua angka diberi label terpisah.
Tampilan daftar memakai warna krem/hijau yang sudah dipakai aplikasi,
dengan ikon pohon untuk rating. Ini layar daftar tambahan, bukan salinan
seluruh detail produk di Figma. Foto pembeli tidak tersedia dalam kontrak
API sehingga avatar menggunakan ikon generik.

Tahap berikutnya: widget cuplikan pada detail produk, tambah/edit ulasan,
upload foto, hapus/lapor, balasan seller, dan moderasi admin.

Validasi: `flutter analyze --no-pub` dan
`flutter test --no-pub test/reviews/reviews_test.dart`.
