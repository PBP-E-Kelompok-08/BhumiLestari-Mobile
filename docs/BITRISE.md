# Bitrise — APK Bhumi Lestari

Konfigurasi yang ditinjau ada di [`../bitrise.yml`](../bitrise.yml). Workflow
`build_app` dipicu manual, memakai Flutter **3.47.9**, Java **17**, root proyek
`.` dan API PWS. Hasilnya adalah **Bhumi Lestari.apk** beserta `github-ci.json`.

## Sebelum menghubungkan akun

1. Commit perubahan konfigurasi/branding, buka PR, dan tunggu seluruh CI hijau.
2. Merge ke `main`, lalu tunggu Flutter CI untuk commit merge tersebut hijau juga.
3. Daftar/login Bitrise menggunakan akun GitHub milik sendiri dan hubungkan repo
   `PBP-E-Kelompok-08/BhumiLestari-Mobile`. Persetujuan organisasi GitHub mungkin
   diperlukan jika repo belum terlihat. Jangan memberikan akses ke repo lain
   yang tidak dibutuhkan.
4. Pilih Flutter, branch `main`, project location `.`, dan konfigurasi dari
   repository (`bitrise.yml`). Jika konfigurasi masih tersimpan di Bitrise,
   tempel isi file ini pada editor YAML lalu simpan.
5. Pilih Linux Android stack sesuai YAML. Periksa kuota/Usage/Billing akun
   sebelum memulai build. Jangan menganggap batas percobaan akun lain adalah
   kuota yang berlaku untuk akun ini.
6. Periksa Triggers/Webhooks: jangan menambahkan build otomatis pada push/PR
   untuk percobaan awal. File YAML ini sengaja tidak memiliki trigger otomatis.

Jangan memulai build dengan template lama Flutter 3.50.2 atau workflow default
`run_tests`; konfigurasi proyek yang sudah teruji masih menggunakan 3.47.9.

## Pembagian pemeriksaan

GitHub Actions menjalankan **semua tes**, termasuk golden images pada Windows,
serta analyzer dan build Android. Tidak ada golden yang dinonaktifkan, diubah
toleransinya, atau dibuat ulang otomatis pada Bitrise.

Golden Windows sebelumnya berbeda dari hasil renderer Linux. Karena itu,
Bitrise memverifikasi CI GitHub untuk **SHA yang sama** melalui
`tools/ci/require_github_ci.py`, sebelum menginstal Flutter dan membangun APK.
Pemeriksaan mewajibkan push run pada `main`, status sukses, serta kedua job
`Analyze and test` dan `Build Android APK` sukses. Run lama yang gagal, commit
berbeda, PR saja, atau CI yang belum selesai tidak lolos.

Repo publik dapat dibaca tanpa token. Jika GitHub membatasi API atau repo
diubah menjadi privat, tambahkan `GITHUB_TOKEN` dengan izin baca Actions sebagai
**Secret** Bitrise. Token tidak diperlukan pada konfigurasi publik normal dan
tidak boleh ditempel ke YAML/repo/log.

## Build dan unduh

1. Pastikan CI untuk commit `main` yang dipilih sudah hijau.
2. Start build → branch `main` → workflow `build_app`.
3. Setelah sukses, buka Artifacts dan unduh **Bhumi Lestari.apk**. Bukti CI
   terdapat pada artifact `github-ci.json`.
4. Gunakan opsi berbagi artifact yang tersedia di akun Bitrise jika diperlukan
   untuk pengumpulan; salin URL APK yang benar ke bagian **Tautan APK** README.
   Jangan memasang URL contoh atau menyatakan build berhasil sebelum run sukses.
5. Uji instalasi pada Android: nama **Bhumi Lestari**, ikon bunga, login, API,
   dan pembukaan/zoom foto ulasan.

`versionCode` pada GitHub dan Bitrise memakai timestamp commit yang sama agar
tidak bergantung pada penghitung build masing-masing layanan.

## Identitas aplikasi dan signing

![Pratinjau ikon Bhumi Lestari](images/app-icon-preview.png)

Label Android berada di `android/app/src/main/res/values/strings.xml`.
Ikon memakai `assets/images/logo.png` yang sudah ada; proporsi dipertahankan.
Adaptive icon memiliki ruang aman terhadap bentuk mask launcher. Ikon Android
lama juga diganti pada seluruh density. Jalankan ulang generator di Windows:

```powershell
.\tools\generate_android_icons.ps1
```

Package/application ID tetap `com.example.bhumilestari_mobile`. Ini bukan nama
yang tampil di launcher. Signing release masih memakai debug key proyek,
sehingga APK dari mesin/CI berbeda bisa memiliki sertifikat berbeda dan gagal
dipasang sebagai update. Keystore release bersama perlu disiapkan untuk
distribusi berkelanjutan; jangan menyimpan key/password di repository.

## Validasi lokal

```powershell
python -m unittest discover -s tools/ci -p "test_*.py"
python tools/ci/require_github_ci.py
flutter analyze --no-pub
flutter test --no-pub
```

Gate dengan HEAD feature branch belum lolos sebelum commit tersebut menjadi
push build `main` yang sukses. Pemeriksaan lokal tidak membuktikan bahwa akun
Bitrise sudah terhubung, kuotanya tersedia, atau build remote berhasil.

Referensi: [Flutter di Bitrise](https://docs.bitrise.io/en/bitrise-ci/getting-started/quick-start-guides/getting-started-with-flutter-projects),
[build manual](https://docs.bitrise.io/en/bitrise-ci/run-and-analyze-builds/starting-builds/starting-builds-manually),
[artifact](https://docs.bitrise.io/en/bitrise-ci/run-and-analyze-builds/managing-build-files/build-artifacts-online),
[harga/kuota](https://bitrise.io/pricing).
