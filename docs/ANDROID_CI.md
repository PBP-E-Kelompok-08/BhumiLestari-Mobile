# Build APK melalui Flutter CI

Workflow `.github/workflows/main.yaml` berjalan pada push ke `main` atau
`feature/reviews-mobile`, pull request ke `main`, dan pemicu manual.
Job quality menjalankan analyzer dan semua tes; job APK berjalan setelah lolos.
Job quality memakai Windows karena golden images dibuat pada Windows;
job build APK tetap memakai Ubuntu. Ini menjaga pemeriksaan gambar tetap ketat
tanpa mengganti baseline atau melonggarkan toleransi pixel.
Flutter dipatok ke 3.47.9 sesuai SDK lokal dan Java ke 17.
Workflow menjalankan build_runner sebelum analyzer, tes, dan build APK untuk
menyiapkan model JSON yang dihasilkan.

Build menggunakan `lib/main.dart` dan API PWS melalui `API_BASE_URL`;
peluncur `main_reviews_preview.dart` tidak dimasukkan sebagai entry point.
Karena itu, layar demo reviews tidak otomatis menjadi halaman awal APK.
Integrasi reviews dengan detail produk/pesanan tetap mengikuti dokumentasi
`REVIEWS_MOBILE.md`.

Setelah workflow di-commit dan di-push, buka GitHub → Actions → Flutter CI →
run terkait. Unduh artifact `app-release-apk`, ekstrak ZIP,
lalu pasang `Bhumi Lestari.apk` pada perangkat Android. Build number mengikuti
timestamp commit, sama dengan workflow Bitrise. Artifact disimpan 14 hari dan memerlukan akses GitHub untuk diunduh.

Pemicu manual baru tersedia di UI setelah workflow ada pada default branch.
Push ke feature/reviews-mobile dapat dipakai untuk build percobaan sebelum merge.

## Signing sementara

Konfigurasi Gradle yang ada masih menandatangani release dengan debug key.
APK ini ditujukan untuk pemasangan dan pengujian kelompok, belum rilis Play Store.
Runner CI baru dapat menghasilkan debug key berbeda, sehingga pemasangan
sebagai pembaruan APK sebelumnya dapat ditolak Android. Sebelum distribusi
berkelanjutan, pasang release keystore tetap melalui GitHub Secrets dan ubah
signingConfig di Gradle. Jangan menyimpan keystore/password dalam Git.

## Validasi

Pemeriksaan lokal tidak membuktikan workflow GitHub berhasil. Keberhasilan APK
ditentukan dari job Build Android APK yang hijau dan pengujian APK pada perangkat.
Golden tests dijalankan bersama tes lain pada Windows. Jika tes visual gagal,
gambar pembanding diunggah sebagai artifact `golden-failures-<run_number>`
selama 7 hari. Periksa gambar tersebut sebelum mengganti baseline. Hasil lokal
yang lolos masih perlu dikonfirmasi pada runner GitHub Windows.

Fixture waktu golden test ulasan memakai tanggal/jam lokal tetap yang
diserialisasi ke UTC. Aplikasi kemudian tetap menjalankan konversi `toLocal()`.
Dengan demikian label jam pada screenshot sama walaupun zona waktu laptop dan
runner berbeda; timestamp UTC nyata dan konversi waktu produksi tidak diubah.


Konfigurasi build manual Bitrise, penghubungan repo, nama/icon Android, dan
batasan signing dijelaskan di [BITRISE.md](BITRISE.md).
