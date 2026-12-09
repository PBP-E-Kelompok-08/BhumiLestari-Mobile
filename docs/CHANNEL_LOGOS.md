# Foto profil channel toko

Daftar channel seller/buyer, header ruang channel, dan Jelajahi menampilkan logo
toko pemilik channel. Sumber API adalah `logo_url` pada objek channel, berasal
dari `User.logo` milik seller, sama seperti profil akun. Tidak ada upload foto
channel terpisah atau perubahan database.

Endpoint yang membawa field baru:

- `GET /api/v1/chat/broadcast/channels/`
- `GET /api/v1/chat/broadcast/channels/explore/`
- `POST /api/v1/chat/broadcast/channels/<id>/add/`
- `GET /api/v1/chat/broadcast/channels/<id>/messages/`

URL media relatif diubah backend menjadi URL absolut sesuai request. Logo yang
belum dipasang bernilai `null`; Flutter tetap menampilkan ikon ketika foto
kosong atau gagal dimuat. Perubahan follow/arsip mempertahankan URL logo.

## Kompatibilitas dan penerapan

Untuk channel yang dinyatakan `is_owner` oleh API, sesi seller dapat menyediakan
foto profil terbaru melalui `UserSession.user['logo_url']`. Ini juga membantu
channel sendiri selama PWS masih menggunakan kontrak lama. Foto sesi tidak
dipakai untuk channel toko lain atau sesi buyer.

Perubahan backend ada pada checkout `BhumiLestari`, branch
`feature/channel-store-logo`: `apps/chat/serializers.py`, `apps/chat/api_views.py`,
dan tes `apps/chat/test_api.py`. Perubahan tersebut perlu di-commit, di-PR,
di-merge, dan di-deploy ke backend PWS agar logo toko lain tersedia untuk semua
pengguna. Perubahan Flutter tetap kompatibel jika `logo_url` belum dikirim.
Branch backend dikirim terpisah dari Flutter. Deployment PWS belum dilakukan;
merge dan deployment backend tetap diperlukan untuk pengguna toko lain.

Setelah Flutter dimuat ulang, buka Chat → Channel → channel toko. Untuk mencoba
perubahan dari terminal `flutter run`, tekan `R` (hot restart). APK terpasang
memerlukan build dan instalasi baru.

## Pengujian

`test/chat/channel_avatar_test.dart` mencakup parsing, perubahan follow/arsip,
API lama, pemilihan foto channel sendiri/toko lain, dan alur daftar → ruang
channel untuk seller serta buyer. Tes backend memeriksa field pada keempat
respons, pembaruan foto, logo kosong, dan autentikasi, memakai database sementara.

Validasi lokal 9 Desember 2026: analyzer Flutter bersih, seluruh **186 tes
Flutter lulus** (termasuk 8 tes avatar baru), dan **9 tes API chat Django lulus**.
Ini belum merupakan uji tampilan pada APK baru atau backend PWS yang sudah
di-deploy.
