# Pengujian ulasan untuk semua peran

Pengujian ini khusus modul ulasan, bukan sertifikasi seluruh fitur aplikasi.
Tidak diperlukan akun buyer/admin PWS untuk menjalankan tes otomatis.

## Hasil lokal — 8 Desember 2026

- Flutter analyzer: tidak ada masalah.
- Seluruh proyek Flutter: **136 tes lulus**; mencakup **81 tes ulasan**.
- Tambahan matriks peran mobile: **28 tes**.
- Backend terisolasi: **65 tes lulus** (54 tes API yang sudah ada dan 11 tes token baru).
- Database tes backend dibuat/dihancurkan di memori; PWS tidak disentuh.

Hasil ini untuk kode lokal saat penyusunan pengujian, bukan hasil build APK atau
run CI baru. Tes mobile akan diverifikasi lagi oleh CI setelah perubahan di-push.

## Matriks cakupan

| Peran / kondisi | Perilaku yang diperiksa | Bukti otomatis |
| --- | --- | --- |
| Guest | Membaca ulasan publik; nama disamarkan dan foto terkunci | Tes daftar/foto Flutter dan API Django |
| Guest | Create, edit, delete, balasan, laporan, moderasi tanpa token tidak dikirim dari mobile | `review_roles_test.dart`, 11 operasi |
| Guest | Request langsung ke endpoint terlindungi ditolak backend | `TokenReviewRolesTest` |
| Buyer dengan pembelian selesai | Membuat, mengedit dan menghapus ulasan sendiri | API Django dengan token DRF dan tes form/management Flutter |
| Buyer tanpa pembelian selesai | Create ditolak; alasan server tampil dan draf tetap ada | API Django dan tes form Flutter |
| Buyer sudah mengulas | Kiriman ganda ditolak 409; draf dipertahankan | API Django dan tes form Flutter |
| Buyer lain | Tidak memperoleh tombol pengelolaan ulasan orang lain; request edit/delete ditolak | Tes widget dan token DRF |
| Buyer melewati batas edit | Tidak memperoleh tombol edit; backend menolak perubahan | Tes widget dan suite API Django |
| Seller pemilik toko | Membalas, mengedit/menghapus balasan, serta melaporkan ulasan; ulasan pembeli tetap ada | Tes widget/service dan token DRF |
| Seller toko lain | Tidak memperoleh tindakan pemilik toko; request balasan/laporan ditolak | Tes widget dan token DRF |
| Seller dengan balasan lama | Edit balasan tidak tersedia; penghapusan balasan tetap tersedia | Tes widget dan suite API Django |
| Seller / admin | Tidak dapat membuat ulasan sebagai pembeli | Token DRF dan tes penanganan 403 Flutter |
| Buyer / seller | Antrean dan tindakan moderasi ditolak meskipun ID laporan diketahui | Tes widget dan token DRF |
| Admin | Melihat laporan, menerima/sembunyikan, menolak, serta menghapus ulasan/laporan | Tes moderasi Flutter dan token DRF |
| Admin | Dapat menghapus ulasan; tidak memperoleh tombol balasan sebagai pemilik toko | Tes widget dan suite API Django |
| Token tidak valid | Backend menolak mutasi; form menampilkan kegagalan dan mempertahankan draf | Token DRF dan tes penanganan 401 Flutter |
| Foto / kegagalan / konkurensi | Validasi lampiran, zoom, konfirmasi, kirim ganda, error dan konflik laporan | Suite `test/reviews/` yang sudah ada |

Fixture `MockClient` Flutter memeriksa kontrak request, tindakan UI dan respons
terhadap izin/error server. Fixture tersebut tidak membuktikan aturan izin di
server. Aturan server diperiksa terpisah dengan `APIClient` Django dan header
`Authorization: Token ...` yang benar-benar diautentikasi DRF.

## Menjalankan Flutter

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

`test/reviews/review_roles_test.dart` otomatis termasuk dalam Flutter CI.
Tes peran tidak membutuhkan jaringan PWS; HTTP diganti dengan respons terkontrol.
Golden images tetap diperiksa pada Windows dengan versi Flutter proyek.

## Menjalankan backend secara terisolasi

Dari root repo mobile, gunakan interpreter yang sudah memiliki dependency
backend (contoh lokasi checkout lokal):

```powershell
& C:\Users\LENOVO\BhumiLestari\env\Scripts\python.exe tools/qa/run_reviews_backend_tests.py --backend-dir C:\Users\LENOVO\BhumiLestari
```

Runner memeriksa direktori backend lalu mengganti konfigurasi sebelum
`django.setup()` dan discovery tes:

- Database SQLite di memori, dibuat/dihancurkan test runner Django.
- Media di direktori sementara dan storage filesystem lokal.
- Cache serta email lokal di memori.
- Password hasher cepat hanya untuk proses tes; tidak mengubah settings proyek.

Runner menjalankan suite `apps.reviews.test_api` dari checkout backend setempat
serta `tools/qa/reviews_backend_roles.py`. Akun, token, produk, pesanan dan
laporan yang dibuat adalah fixture database tes, bukan data lokal/PWS pengguna.
Backend tidak di-clone atau diubah oleh runner. Suite backend ini belum dipasang
ke workflow GitHub mobile karena membutuhkan checkout dan dependency Django.

## Batas hasil pengujian

Hasil lulus membuktikan perilaku kode pada lingkungan tes. Hasil tersebut belum
membuktikan deployment PWS sama dengan checkout, konfigurasi jaringan/perangkat,
atau seluruh alur pembelian sampai pesanan selesai pada APK. Uji perangkat dan
integrasi checkout tetap dicatat terpisah; jangan menaikkan statusnya menjadi
"teruji langsung" hanya karena tes otomatis lulus.
