# Reviews mobile — fondasi sementara

Matriks izin guest/buyer/seller/admin dan cara menjalankan pengujian Flutter
serta backend terisolasi tersedia di [REVIEWS_ROLE_TESTS.md](REVIEWS_ROLE_TESTS.md).

## Pratinjau Figma lokal

`flutter run --no-pub -d web-server --web-port 8087 -t lib/main_reviews_preview.dart`

Peluncur ini menampilkan komposisi contoh dari frame Figma `778:202`,
dibatasi 412 × 915 logical pixels. Aset pembeli/produk dan angka contoh
hanya untuk membandingkan desain, bukan data PWS. Widget produksi
`ProductReviewSnippet` menerima data, avatar, dan callback dari pemanggil.
Tombol **Lihat Ulasan Lain** membuka halaman daftar demo yang interaktif.
Tombol **Tulis Ulasan** membuka form rating/komentar. Kiriman demo hanya
ditambahkan ke memori pratinjau, lalu muncul pada cuplikan dan daftar.
Aksi toko/chat/cart masih menampilkan keterangan pratinjau.

Font dibundel lokal (Noto Sans Kannada UI, Prompt, Bakbak One) berikut
lisensinya dalam `assets/fonts`. Gambar rating mengikuti aset pohon Figma.
Golden test mencakup render mobile dan navigasi daftar ulasan.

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
Tombol **Lihat Ulasan** pada `ProdukCard` sekarang membuka `/reviews/product`
(`AppRouteNames.productReviews`) dengan objek `Produk` dari API. Halaman ini
memakai `ProductReviewSnippet` dari frame Figma `778:202` dengan komentar,
rating, dan jumlah ulasan nyata, tanpa pelanggan atau foto contoh. Header produk
memakai nama dan gambar produk API. Avatar pembeli generik karena API tidak
menyediakan fotonya. Halaman ini merupakan penghubung ke bagian ulasan, bukan
implementasi seluruh detail produk, rekomendasi, chat, atau checkout di frame.
Komponen cuplikan yang sama dapat dipasang pada detail produk bersama Regina.

**Lihat Ulasan Lain** membuka daftar lengkap di `/reviews/store`,
menggunakan `produk.seller.id` (ID SellerProfile) dan `produk.id` (UUID produk).
Daftar difilter untuk produk yang dipilih, sedangkan ringkasan tetap seluruh toko.
Data ID yang tidak lengkap menampilkan pesan dan tidak membuka daftar toko lain.
`ProdukPage` memuat ulang katalog setelah halaman ulasan ditutup agar rating dan
jumlah ulasan mengikuti data backend. Guest dapat membaca ulasan; token dan
izin backend tetap mengatur foto serta tindakan pembeli/penjual/admin.
**Tulis Ulasan** meminta login untuk guest, lalu memakai form produksi dengan ID
produk dan toko asli. Backend tetap memeriksa peran, pembelian selesai, dan
duplikasi; respons gagal mempertahankan draft. Setelah sukses, cuplikan dimuat
ulang dari API. Form juga masih perlu dihubungkan dari pesanan selesai oleh
modul Checkout. Daftar lengkap memakai font lokal, komentar dalam bidang putih,
dan ikon pohon aset Figma; filter, pagination, dan seluruh aksi tetap tersedia.

Ringkasan rating dari backend selalu untuk seluruh toko. Daftar ulasan
dapat difilter per produk sehingga kedua angka diberi label terpisah.
Tampilan daftar memakai warna krem/hijau yang sudah dipakai aplikasi,
dengan ikon pohon untuk rating. Ini layar daftar tambahan, bukan salinan
seluruh detail produk di Figma. Foto pembeli tidak tersedia dalam kontrak
API sehingga avatar menggunakan ikon generik.

## Form tulis ulasan

Route `/reviews/write` menerima `ReviewFormArguments` (storeId, productId,
storeName, productName). Kirim ID SellerProfile dan UUID produk dari pesanan
selesai. Widget tidak menebak produk atau kelayakan pembeli.
`ReviewService.create` mengirim POST JSON dengan token melalui client bersama.
Server tetap memvalidasi role, pembelian selesai, dan duplikasi ulasan.
Guest/permission error ditampilkan tanpa menghapus draft. Setelah sukses,
route mengembalikan `StoreReview`; pemanggil harus memuat ulang daftar/summary.

Form memakai gaya warna/font aplikasi, rating pohon 1–5, komentar opsional
maksimal 1.000 karakter, indikator request, dan penguncian kirim ganda.
Form ini pengembangan yang selaras desain, bukan layar form yang disediakan
dalam frame Figma. Peluncur demo tidak mengirim ke PWS; label teknis demo
tidak ditampilkan dalam form agar tampilan menyerupai aplikasi akhirnya.

Tahap berikutnya: integrasi dengan detail Produk dan pesanan selesai, uji akun
lintas peran di PWS, lalu penyelarasan desain akhir bersama pemilik modul terkait.

## Laporan dan balasan seller

Backend saat ini membatasi laporan dan balasan pada pemilik toko, bukan buyer
atau seller toko lain. Flutter memakai `seller_profile.id` dari session Users
untuk mencocokkan toko yang sedang dibuka. Jika identitas belum diketahui,
aksi seller disembunyikan. `managedStoreId` dapat disuplai oleh pemanggil yang
sudah memuat profil; backend tetap memvalidasi kepemilikan pada setiap request.

Menu **Laporkan ulasan** menerima alasan 5–300 karakter. Sukses mengirim ke
antrean moderasi, tidak menghapus/menyembunyikan ulasan secara langsung.
Error duplikat, throttle, dan izin ditampilkan di dialog tanpa menghapus draft.

**Balas ulasan** POST `{pesan}` (maks. 300 karakter) dan membaca respons review
langsung, bukan envelope `{ulasan}`. Edit balasan memakai PATCH; opsi edit
ditampilkan jika timestamp creation berumur kurang dari 1 hari. Server tetap
menjadi penentu batas waktu. Hapus balasan memakai DELETE setelah konfirmasi;
ulasan dan foto pembeli tetap ada. Draft dipertahankan saat request gagal.

Demo: buka **Lihat Ulasan Lain**, pilih ikon akun di kanan atas, lalu
**Sebagai penjual**. Coba laporan, tambah/edit/hapus balasan. **Sebagai pembeli**
mengembalikan menu edit/hapus ulasan sendiri. Pergantian peran hanya tersedia
di peluncur lokal dan memakai MockClient; tidak mengganti akun produksi.

## Edit dan hapus ulasan

Model membaca `milik_saya`, `bisa_diedit`, dan `bisa_dihapus` dari DRF;
flag yang tidak tersedia dianggap false. Menu pada kartu hanya menampilkan
aksi yang diizinkan server. Admin/staff dapat menghapus jika flag server
mengizinkannya. Backend tetap memvalidasi ownership dan batas edit 7 hari.

Edit memakai `ReviewFormPage(initialReview: review)` dengan rating/komentar
awal, lalu PATCH `/api/v1/reviews/<id>/`. Foto tidak diubah oleh form edit.
Error server mempertahankan draft. Hapus membutuhkan konfirmasi sebelum
DELETE; cancel tidak mengirim request, dan error tidak menghapus kartu.
Setelah berhasil, daftar dan ringkasan dimuat ulang pada halaman pertama
dengan filter sebelumnya. Callback `onReviewChanged` memberi tahu pemanggil
agar cuplikan produk juga dapat diperbarui.

Dalam demo, buat ulasan dahulu, buka **Lihat Ulasan Lain**, lalu menu tiga titik
pada ulasanmu. Ulasan contoh milik orang lain tidak memiliki menu pengelolaan.
Edit/hapus demo hanya mengubah data dalam memori pratinjau.

## Foto ulasan

Form memakai `file_selector` untuk memilih JPG/PNG/WEBP dari perangkat.
Maksimal 3 foto, 2 MiB per foto, mengikuti Django. MIME dibaca dari header
file dan gambar harus bisa didekode. Cancel atau batch yang tidak valid tidak
menghapus pilihan lama. Foto dapat dihapus sebelum kirim; pemilihan/penghapusan
dikunci selama submit. Tidak ada perubahan foto pada operasi edit di tahap ini.

Tanpa foto, create tetap memakai JSON. Dengan foto, `ApiClient.postMultipart`
mengirim `produk_id`, `rating`, `komentar`, serta field `foto` berulang dengan
filename dan MIME. Boundary dikelola http, token DRF tetap disertakan, dan
timeout berlaku sampai body respons selesai dibaca. Backend tetap memvalidasi
ulang integritas file, jumlah/ukuran, dan kelayakan pembeli.

Demo memproses multipart melalui MockClient dan menyimpan foto sebagai data URI
dalam memori, tanpa mengunggahnya ke PWS. Data hilang saat pratinjau direstart.
Setelah perubahan dependency/plugin, hentikan Flutter lalu jalankan ulang
`flutter run --no-pub -d web-server --web-port 8087 -t lib/main_reviews_preview.dart`.

Validasi: `flutter analyze --no-pub` dan
`flutter test --no-pub test/reviews/`.

## Moderasi admin

Route `AppRouteNames.reviewModeration` membuka antrean laporan menggunakan
client/token session bersama. Backend membatasi akses dengan `IsAdminUser`;
guest/non-admin menerima pesan akses, tanpa menampilkan tindakan moderasi.
Tidak ada pergantian peran lokal pada route produksi.

`ModerationService.list` memakai `GET /api/v1/reviews/laporan/` dengan filter
`status=menunggu|diterima|ditolak|semua` serta pagination. Detail laporan,
pelapor, alasan, toko, dan ulasan tersedia di kartu yang dapat dibuka;
tidak memanggil GET detail karena endpoint tersebut hanya menerima PATCH.

Tindakan untuk laporan berstatus menunggu selalu memerlukan konfirmasi:

| Tindakan | PATCH `{aksi}` | Dampak |
| --- | --- | --- |
| Terima & sembunyikan | `terima` | Ulasan disembunyikan dari publik; laporan menjadi diterima. |
| Tolak laporan | `tolak` | Ulasan tetap tampil; laporan menjadi ditolak. |
| Hapus ulasan | `hapus` | Ulasan beserta foto, balasan, dan semua laporan terkait dihapus permanen; respons 204. |

Request dikunci selama proses, antrean dimuat ulang setelah sukses, dan laporan
yang sudah diproses hanya dapat dibaca. Respons 404/409 memuat ulang antrean
untuk menangani laporan yang lebih dulu diproses admin lain. Error lain dapat
dicoba ulang tanpa berpura-pura mengubah status lokal.

Pratinjau: buka **Lihat Ulasan Lain** → ikon akun → **Sebagai penjual**, lalu
laporkan salah satu ulasan. Buka ikon perisai **Moderasi admin (pratinjau)**,
buka kartu laporan dan pilih tindakan. Kembali ke daftar untuk melihat dampaknya.
Filter **Semua** memperlihatkan laporan diterima/ditolak; penghapusan permanen
juga menghapus laporannya. Data serta pergantian peran ini hanya di memori
peluncur lokal, tanpa request ke PWS. Cuplikan ulasan baru ikut dibersihkan
jika ulasan tersebut disembunyikan/dihapus melalui alur demo.

Pengujian mencakup token/kontrak request, izin, filter/pagination, konfirmasi,
penguncian kirim ganda, konflik laporan, dan ketiga alur penjual → admin → publik
di MockClient. Validasi dengan akun nyata di PWS dan integrasi modul lain tetap
perlu dilakukan sebelum menyatakan fitur siap untuk penggunaan akhir.


## Penyegaran daftar ulasan

Daftar memakai ringkasan toko dua kolom, kartu ulasan dengan teks lebih besar,
filter rating horizontal, dan menu pengurutan ringkas. Ringkasan tetap milik
seluruh toko; jumlah hasil mengikuti filter produk/rating.

Tombol **Muat ulasan lainnya** menambahkan hasil halaman API berikutnya ke
daftar yang sama tanpa mengganti ulasan sebelumnya. Kegagalan memuat tambahan
mempertahankan daftar dan menyediakan coba ulang. Mengganti filter, urutan,
pull-to-refresh, atau menyelesaikan perubahan ulasan memuat ulang dari halaman
pertama. Respons request lama diabaikan setelah filter berubah. Efek stretching
dan glow dimatikan pada daftar dan filter horizontal; pull-to-refresh tetap aktif.


Urutan halaman ulasan produk: identitas produk → informasi toko → cuplikan
ulasan. Rata-rata ditulis konsisten dengan satu desimal dan skala yang sama
(misalnya `5.0 / 5.0`) pada cuplikan maupun ringkasan daftar. Rating individual
dan pilihan filter tetap berupa bilangan bulat 1–5.

Foto tersedia melalui form ulasan baru (maks. 3 foto, 2 MB/foto, JPG/PNG/WEBP).
Daftar ulasan menampilkan thumbnail jika server mengizinkan akses; tamu melihat
keterangan login ketika foto terkunci. Cuplikan produk saat ini hanya memuat
teks ulasan. Video dan pengambilan langsung dari kamera belum tersedia.


## Membuka dan memperbesar foto ulasan

Thumbnail foto pada kartu ulasan dapat diketuk untuk membuka penampil layar
penuh, dimulai dari foto yang dipilih. Pengguna dapat mencubit (1–4x), mengetuk
dua kali untuk zoom/reset, menggeser gambar saat diperbesar, serta berpindah foto
melalui swipe atau panah. Swipe antar-foto dinonaktifkan saat gambar diperbesar
agar tidak bertabrakan dengan pan; tombol reset zoom tetap tersedia.

Tombol tutup atau tombol kembali perangkat mengembalikan pengguna ke daftar
ulasan. Foto gagal dimuat menyediakan coba ulang. Foto terkunci tetap tidak
dimuat atau diberi tombol pembuka; penampil hanya menerima URL yang sudah
diberikan backend sesuai izin akun. Ini belum mencakup zoom foto katalog produk.

Tes `review_photo_viewer_test.dart` memakai PNG lokal melalui respons HTTP
terkontrol untuk memeriksa foto terkunci, pilihan thumbnail, pinch/double-tap,
navigasi foto, penutupan, dan coba ulang.


## Identitas produk dan toko pada form ulasan

Halaman ulasan produk dan form tulis ulasan memakai foto dari `Produk.imageUrl`
yang sama dengan katalog. `ReviewFormArguments.productImageUrl` bersifat opsional;
URL relatif diselesaikan terhadap base URL API. Foto ditampilkan utuh dengan
`BoxFit.contain`, sementara foto kosong/gagal memakai ikon pengganti.
Saat membuka daftar dari produk lalu mengedit ulasannya, konteks foto produk
ikut diteruskan. Daftar seluruh toko tanpa konteks foto tetap memakai fallback.

Profil toko pada ringkasan produk dan daftar memakai `ReviewStoreHeader` yang
sama: ikon toko 44 px, nama Prompt 15 px, dan keterangan 12 px. Nama serta
keterangan dapat membungkus di layar sempit dan saat ukuran teks diperbesar.
Rating seluruh toko dan jumlah hasil produk tetap dibedakan.
