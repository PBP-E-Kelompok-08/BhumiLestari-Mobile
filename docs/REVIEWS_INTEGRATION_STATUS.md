# Penyelesaian integrasi ulasan — 9 Desember 2026

Branch `fix/reviews-related-integration` menyatukan pekerjaan lokal ulasan dan
integrasi terkait dengan `main` setelah PR #33 serta commit PR #32
(`feat/cart-page`, `a545a88`). Riwayat commit teman tetap dipertahankan.
PR integrasi ini dapat ditinjau sebagai satu kesatuan; PR #32 tidak di-merge
atau ditutup otomatis oleh agen.

## Perubahan siap ditinjau

- Footer admin bertahan pada moderasi saat loading, kosong, error, dan navigasi
  berulang dari laporan. Pagination moderasi disembunyikan jika hanya satu halaman.
- Setiap item pesanan memakai foto produk yang sesuai ID, pada daftar dan detail.
  Produk hilang atau foto gagal dimuat memakai placeholder. Lookup foto dipisah
  menurut peran dan di-refresh bersama daftar pesanan.
- Menu akun, pengaturan akun, daftar/header channel, dan Jelajahi menggunakan
  foto yang tersedia. Foto channel lain berasal dari API pemilik toko, tidak
  meminjam foto sesi pengguna. API backend ada di `feature/channel-store-logo`.
- Rata-rata rating ditulis konsisten dengan satu desimal, contoh `5.0 / 5.0`.
- Navigasi Riwayat Beli mengikuti rute PR #32, termasuk penyorotan tab dan tes
  penolakan akses untuk peran lain. Aturan akun admin dari PR #33 dipertahankan.

## Pemeriksaan dan batas hasil

Backend: 109 tes gabungan ulasan/peran, dashboard, checkout, dan chat lulus pada
SQLite di memori dan media sementara. Lima tes pengaman CI Bitrise juga lulus.
Pengujian ini tidak mengubah akun, password, pesanan, atau database PWS.

Flutter: code generation berhasil, analyzer bersih, dan seluruh **189 tes lulus**.
Lockfile diselaraskan dengan dependency tes bawaan Flutter 3.47.9 yang dipakai CI.
Percobaan build release lokal dihentikan karena tidak menghasilkan keluaran
atau APK baru. Artefak APK yang lebih lama tidak dipakai sebagai bukti build ini.
Build APK terbaru dan CI pada commit integrasi belum terverifikasi.
Screenshot golden diperbarui hanya untuk perubahan format rating yang diminta.
Direktori `test/reviews/failures/` adalah artefak diagnosis lama dan tidak
disertakan dalam commit.

## Setelah review

1. Review dan merge PR integrasi mobile setelah pemeriksaan CI lulus.
2. Review, merge, dan deploy PR logo channel backend ke PWS.
3. Bangun APK dari `main` yang sudah hijau melalui workflow Bitrise `build_app`.
4. Uji akun nyata: buyer menyelesaikan pesanan dan menulis ulasan; seller membalas
   serta melihat dashboard; admin berpindah moderasi/laporan. Cocokkan foto
   channel toko lain sesudah backend di-deploy.

Signing APK masih mengikuti konfigurasi proyek saat ini. Pengujian otomatis dan
build yang berhasil tidak menggantikan uji alur akun nyata pada APK terbaru.

## Status pengiriman

Perubahan mobile dan backend telah di-commit lokal. Push dari lingkungan agen
gagal karena Git Credential Manager Windows mengembalikan `Access is denied`
saat membaca login tersimpan; tidak ada kredensial yang dicetak atau diubah.
Script lokal `Documents/Codex/publish-bhumi.ps1` disiapkan untuk dijalankan dari
terminal pribadi: push kedua branch dan buat draft PR melalui login Git yang
sudah tersedia. Sampai script berhasil, perubahan ini belum ada di remote.
