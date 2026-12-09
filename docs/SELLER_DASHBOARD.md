# Ringkasan, laporan penjualan, dan pesanan mobile

Integrasi disiapkan dari `main` mobile `145871b` setelah PR #27, #28, dan #29.
Nama file template Regina tetap dipakai: `seller_summary.dart`,
`seller_report.dart`, dan `order_list.dart`.

## Route dan peran

| Route | Peran | API |
| --- | --- | --- |
| `/seller/summary` | Seller | `GET /api/v1/dashboard/seller/summary/` |
| `/sales-report` | Seller, admin | `GET /api/v1/dashboard/sales-report/?period=bulanan|mingguan` |
| `/orders` | Buyer, seller | `GET /api/v1/checkout/orders/?page=1&status=...` |
| Detail dari kartu pesanan | Buyer, seller | `GET /api/v1/checkout/orders/<id>/` |

`DashboardRoute` membaca sesi pengguna sebelum membuka halaman terlindungi.
Guest diarahkan untuk login; peran yang tidak diizinkan mendapat pesan akses.
API tetap menjadi pemeriksa izin utama. Token disimpan/dikirim melalui
`UserSession.apiClient`, sama dengan modul autentikasi dan ulasan.

Tab Ringkasan seller sekarang memakai route tersendiri. Route awal `/` tetap
membuka katalog, sehingga klik Ringkasan tidak lagi hanya melakukan pop ke katalog.
Tab Pesanan dan Laporan Penjualan menyorot destinasi yang benar.

## Data halaman

- Ringkasan: nama toko, jumlah produk/pesanan, pendapatan bulanan, grafik tujuh
  hari, produk terlaris, serta rating toko dari `reviews.ringkasan`.
- Laporan: pendapatan, rata-rata pesanan, pertumbuhan, produk terlaris, kartu
  ulasan, dan tabel rating per produk (seller) atau per toko (admin).
- Angka, scope toko, batas periode, pertumbuhan dan total mengikuti backend;
  mobile tidak menghitung ulang pendapatan atau mengarang angka pengganti.
  Blok ulasan bulanan backend memakai jendela 30 hari, sedangkan penjualan
  bulanan memakai bulan kalender. Integrasi mempertahankan kontrak tersebut.
- Pesanan: ringkasan status seluruh pesanan milik peran yang login. Label
  "Pesanan Selesai" tidak menyatakan "bulan ini" karena endpoint tidak memberikan
  batas bulanan untuk count ini.

Halaman mendukung loading, data kosong, error/izin, coba ulang, dan refresh.
Data tidak lengkap diperlakukan sebagai kegagalan, bukan angka nol palsu.
Pergantian periode mengabaikan respons lama. Daftar pesanan memakai pagination
tambahan; kegagalan tambahan mempertahankan item yang sudah dimuat.
Stretch/glow dimatikan pada daftar baru, dan layout diuji pada lebar 320 px
dengan ukuran teks 1,4×.

## Status pesanan dan ulasan

| Peran | Status awal | Tombol | PATCH body | Status berikutnya |
| --- | --- | --- | --- | --- |
| Seller | `diproses` | Tandai Dikirim | `{"action":"ship"}` | `dikirim` |
| Buyer | `dikirim` | Pesanan Diterima | `{"action":"complete"}` | `selesai` |

Kedua aksi memerlukan konfirmasi dan dikunci saat request berlangsung.
UI memakai respons server setelah sukses. Penolakan/transisi yang sudah berubah
memuat ulang detail untuk menyelaraskan status dengan server.

Buyer mendapat tombol **Tulis Ulasan** untuk setiap produk pada pesanan selesai.
Karena serializer pesanan belum membawa ID toko/foto, mobile mengambil detail
produk melalui `GET /api/v1/products/<product_id>/`, membaca envelope `data`,
lalu meneruskan seller ID, nama, dan foto katalog ke `ReviewFormPage`.
Produk yang sudah dihapus tidak diberi tombol kirim ulasan baru. Backend ulasan
tetap menentukan kelayakan, duplikasi, dan izin kiriman.

## Pemeriksaan

Hasil lokal 9 Desember 2026: analyzer bersih, **169 tes Flutter lulus**
(termasuk 33 tes integrasi dashboard baru), serta **35 tes API Django
dashboard/checkout lulus** pada database sementara. Ketiga endpoint PWS
ringkasan, laporan dan pesanan merespons 403 tanpa token, sesuai pembatasan
autentikasi. Belum ada build APK baru atau uji akun nyata PWS untuk perubahan ini.

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

Tes dashboard mencakup kontrak/token, data nyata/kosong/tidak lengkap, error,
periode, respons terlambat, pagination/filter, konfirmasi/kirim ganda, transisi
status, konteks ulasan, produk dihapus, izin route, dan navigasi Ringkasan.
Tidak diperlukan akun/token PWS untuk tes otomatis.

Suite Django dashboard/checkout dapat dijalankan terisolasi dari root mobile:

```powershell
& C:\Users\LENOVO\BhumiLestari\env\Scripts\python.exe tools/qa/run_dashboard_backend_tests.py --backend-dir C:\Users\LENOVO\BhumiLestari
```

Runner memakai database SQLite di memori, storage/media sementara, cache dan
email lokal. Backend/PWS serta akun pengguna tidak diubah. File kontrak backend
yang dipakai telah dibandingkan dengan `main` GitHub saat pemeriksaan.

`android/build/reports/problems/problems-report.html` adalah hasil generate
Gradle yang sempat terlacak. File tersebut dihapus dari source dan
`/android/build/` ditambahkan ke `.gitignore`.

Pengujian otomatis bukan bukti build APK baru atau pengujian akun nyata di PWS.
Uji perangkat sebelum commit/PR: seller membuka Ringkasan, Laporan dan Pesanan;
buyer membuka Riwayat Beli, menyelesaikan pesanan dikirim dan menulis ulasan;
admin membuka laporan seluruh toko. Perubahan status pada PWS dilakukan hanya
pada pesanan uji yang memang disiapkan untuk itu.
