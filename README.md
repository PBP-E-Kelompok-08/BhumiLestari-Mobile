# Proyek Akhir Kelompok 8 - PBP E

## BhumiLestari (Mobile Version)

> Integrasi Flutter Framework - Django Web API Service

## Identitas Kelompok
| Nama | NPM |
| --- | --- |
| Alfarrel Ersya Balawa | 2506656406 |
| Athifah Mufidah | 2506612045 |
| Nurfadhil Kurniawan | 2506540765 |
| Regina Gunadi | 2506542852 |
| Sultan Noor Dafiq | 2506600713 |

## Deskripsi Aplikasi
<div align ="justify">
Marketplace yang menjual berbagai macam produk eco-friendly (pakaian, perlengkapan sehari-hari, home & kitchen supplies, furniture, beauty & care) dari penjual yang telah terverifikasi.
</div>

## Peran Pengguna Aplikasi
<div align = "justify">
Semua orang yang peduli terkait masalah lingkungan dan ingin berusaha mengurangi dampaknya dengan menggunakan produk eco-friendly. Pada aplikasi terdapat 4 peran: Guest, Buyer, Seller, dan Admin.
</div>

| Peran | Keterangan |
| --- | --- |
| Guest | Pengunjung yang belum login, hanya dapat melihat katalog produk |
| Buyer | Pembeli yang sudah login, dapat melihat katalog dan berbelanja, memberi review |
| Seller | Penjual, mengelola produk tokonya sendiri (tambah, ubah, hapus) |
| Admin | Admin, memverifikasi produk penjual (menyetujui atau menolak) |

## Daftar Modul & Pembagian Kerja Anggota
| Nomor | Modul | Fungsi | Pemilik |
| --- | --- | --- | --- |
| 1. | User | Laman Profile, Login/Sign Up Pembeli/Penjual | Nurfadhil Kurniawan |
| 2. | Produk | Laman Katalog Produk | Regina Gunadi |
| 3. | Chat | Laman Chat Penjual/Pembeli | Alfarrel Ersya Balawa |
| 4. | Ulasan Toko | Laman Ulasan + Rating Toko | Sultan Noor Dafiq |
| 5. | Keranjang | Laman Keranjang & Checkout | Athifah Mufidah |

## Alur Pengintegrasian Data
Backend menggunakan Django REST Framework dengan autentikasi token untuk
endpoint privat. Dokumentasi endpoint lengkap tersedia di
[`docs/API_ENDPOINTS.md`](docs/API_ENDPOINTS.md).

Base URL production:

```text
https://sultan-noor-bhumilestari.pws.cs.ui.ac.id
```

Untuk menjalankan aplikasi dengan backend lokal pada Android emulator:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

### Endpoint DRF Modul Produk - Regina Gunadi
| Operasi | Guest | Buyer | Seller | Admin |
|---|---|---|---|---|
| Create | - | - | `POST /api/v1/products/mine/` | - |
| Read (daftar produk) | `GET /api/v1/products/` | `GET /api/v1/products/` | `GET /api/v1/products/mine/` | `GET /api/v1/products/verifikasi/` |
| Read (detail per produk) | `GET /api/v1/products/<product_id>/` | `GET /api/v1/products/<product_id>/` | `GET /api/v1/products/mine/<product_id>/` | - |
| Update | - | - | `POST /api/v1/products/mine/<product_id>/` | `POST` / `PATCH /api/v1/products/<product_id>/tinjau/` |
| Delete | - | - | `DELETE /api/v1/products/mine/<product_id>/` | - |

### Endpoint DRF Modul Ulasan Toko - Sultan Noor Dafiq
| Operasi | Guest | Buyer | Seller | Admin |
|---|---|---|---|---|
| Create | - | `POST /api/v1/reviews/toko/<store_id>/` | `POST /api/v1/reviews/<review_id>/balasan/` | - |
| Read (daftar ulasan toko) | `GET /api/v1/reviews/toko/<store_id>/` | `GET /api/v1/reviews/toko/<store_id>/` | `GET /api/v1/reviews/toko/<store_id>/` | `GET /api/v1/reviews/laporan/` |
| Read (ulasan sendiri) | - | `GET /api/v1/reviews/saya/` | - | - |
| Update | - | `PATCH /api/v1/reviews/<review_id>/` | `PATCH /api/v1/reviews/<review_id>/balasan/` | `PATCH /api/v1/reviews/laporan/<report_id>/` |
| Delete | - | `DELETE /api/v1/reviews/<review_id>/` | `DELETE /api/v1/reviews/<review_id>/balasan/` | - |
| Report | - | - | `POST /api/v1/reviews/<review_id>/laporan/` (pemilik toko) | `GET /api/v1/reviews/laporan/` |

### Endpoint DRF Modul Keranjang & Checkout - Athifah Mufidah
| Operasi | Guest | Buyer | Seller | Admin |
|---|---|---|---|---|
| Create (item keranjang) | - | `POST /api/v1/checkout/cart/items/` | - | - |
| Create (pesanan) | - | `POST /api/v1/checkout/orders/` | - | - |
| Read (keranjang) | - | `GET /api/v1/checkout/cart/` | - | - |
| Read (ringkasan checkout) | - | `GET /api/v1/checkout/summary/` | - | - |
| Read (pesanan) | - | `GET /api/v1/checkout/orders/`<br>`GET /api/v1/checkout/orders/<order_id>/` | `GET /api/v1/checkout/orders/`<br>`GET /api/v1/checkout/orders/<order_id>/` | - |
| Update (item keranjang) | - | `PATCH /api/v1/checkout/cart/items/<item_id>/`<br>`PATCH /api/v1/checkout/cart/selection/` | - | - |
| Update (status pesanan) | - | `PATCH /api/v1/checkout/orders/<order_id>/` | `PATCH /api/v1/checkout/orders/<order_id>/` | - |
| Delete | - | `DELETE /api/v1/checkout/cart/items/<item_id>/` | - | - |

### Endpoint DRF Modul Chat - Alfarrel Ersya Balawa
| Operasi | Guest | Buyer | Seller | Admin |
|---|---|---|---|---|
| Create (sesi AI & kirim pesan) | - | `POST /api/v1/chat/sessions/ai/`<br>`POST /api/v1/chat/sessions/<session_id>/send/`<br>`POST /api/v1/chat/sessions/<session_id>/direct-send/` | `POST /api/v1/chat/sessions/<session_id>/direct-send/` | `POST /api/v1/chat/sessions/<session_id>/direct-send/` |
| Create (konteks produk sesi) | - | `POST /api/v1/chat/sessions/<session_id>/products/` | `POST /api/v1/chat/sessions/<session_id>/products/` | - |
| Create (rating sesi) | - | `POST /api/v1/chat/sessions/<session_id>/rating/` | - | - |
| Create (knowledge base bot) | - | - | `POST /api/v1/chat/seller/knowledge/` | - |
| Create (pesan siaran channel) | - | - | `POST /api/v1/chat/broadcast/channels/<channel_id>/messages/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/send/` | - |
| Read (pencarian penjual) | - | `GET /api/v1/chat/sellers/search/` | `GET /api/v1/chat/sellers/search/` | `GET /api/v1/chat/sellers/search/` |
| Read (daftar sesi inbox) | - | `GET /api/v1/chat/buyer/sessions/` | `GET /api/v1/chat/seller/sessions/` | - |
| Read (riwayat pesan sesi) | - | `GET /api/v1/chat/sessions/<session_id>/messages/` | `GET /api/v1/chat/sessions/<session_id>/messages/` | `GET /api/v1/chat/sessions/<session_id>/messages/` |
| Read (pengaturan & knowledge bot) | - | - | `GET /api/v1/chat/seller/settings/`<br>`GET /api/v1/chat/seller/knowledge/`<br>`GET /api/v1/chat/seller/knowledge/<knowledge_id>/` | - |
| Read (channel & pesan siaran) | - | `GET /api/v1/chat/broadcast/channels/`<br>`GET /api/v1/chat/broadcast/channels/explore/`<br>`GET /api/v1/chat/broadcast/channels/<channel_id>/messages/` | `GET /api/v1/chat/broadcast/channels/`<br>`GET /api/v1/chat/broadcast/channels/explore/`<br>`GET /api/v1/chat/broadcast/channels/<channel_id>/messages/` | `GET /api/v1/chat/broadcast/channels/`<br>`GET /api/v1/chat/broadcast/channels/explore/`<br>`GET /api/v1/chat/broadcast/channels/<channel_id>/messages/` |
| Update (handover AI/direct & arsip sesi) | - | `POST /api/v1/chat/sessions/<session_id>/escalate-to-seller/`<br>`POST /api/v1/chat/sessions/<session_id>/switch-to-ai/`<br>`POST /api/v1/chat/sessions/<session_id>/archive/` | `POST /api/v1/chat/sessions/<session_id>/archive/` | `POST /api/v1/chat/sessions/<session_id>/archive/` |
| Update (pengaturan & knowledge bot) | - | - | `POST/PUT/PATCH /api/v1/chat/seller/settings/`<br>`PUT/PATCH /api/v1/chat/seller/knowledge/<knowledge_id>/`<br>`POST /api/v1/chat/seller/knowledge/<knowledge_id>/toggle/` | - |
| Update (tambah, follow, arsip channel) | - | `POST /api/v1/chat/broadcast/channels/<channel_id>/add/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/follow/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/archive/` | `POST /api/v1/chat/broadcast/channels/<channel_id>/add/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/follow/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/archive/` | `POST /api/v1/chat/broadcast/channels/<channel_id>/add/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/follow/`<br>`POST /api/v1/chat/broadcast/channels/<channel_id>/archive/` |
| Delete (konteks produk sesi) | - | `DELETE /api/v1/chat/sessions/<session_id>/products/`<br>`POST/DELETE /api/v1/chat/sessions/<session_id>/products/delete/` | `DELETE /api/v1/chat/sessions/<session_id>/products/`<br>`POST/DELETE /api/v1/chat/sessions/<session_id>/products/delete/` | - |
| Delete (knowledge base bot) | - | - | `DELETE /api/v1/chat/seller/knowledge/<knowledge_id>/` | - |
| Report | - | `POST /api/v1/chat/reports/` | `POST /api/v1/chat/reports/` | - |

## Navigasi Aplikasi

Navigasi Flutter menggunakan named route yang dipusatkan pada
`lib/navigation/app_router.dart`. Route lama `/produk` tetap dipertahankan
sebagai alias agar kompatibel dengan pekerjaan anggota lain.

| Route | Halaman |
|---|---|
| `/` | Beranda/Ringkasan |
| `/products` | Produk |
| `/cart` | Keranjang |
| `/orders` | Pesanan atau riwayat pembelian |
| `/sales-report` | Laporan penjualan |
| `/chat` | Chat pembeli |
| `/profile` | Profil pengguna |
| `/admin/products` | Verifikasi produk admin |
| `/admin/reviews` | Moderasi ulasan admin |

Bottom navigation disusun berdasarkan role:

| Role | Menu utama |
|---|---|
| Guest | Produk, Login |
| Buyer | Produk, Keranjang, Riwayat Beli, Chat, Pengguna |
| Seller | Ringkasan, Produk, Pesanan, Laporan Penjualan, Chat, Pengguna |
| Admin | Verifikasi Produk, Moderasi Ulasan, Laporan Penjualan, Pengguna |

## Tautan Design Figma 
https://www.figma.com/design/JG0Xg7sLjXzbTzazoMqXJY/Project-E08?m=auto&t=nzirHQ1MJJJQBQYP-6

## Build dan Distribusi Android

Nama aplikasi Android: **Bhumi Lestari**, dengan ikon bunga dari logo proyek.
Konfigurasi Bitrise dan cara menghubungkan repo tersedia di
[docs/BITRISE.md](docs/BITRISE.md). Build Bitrise dipicu manual setelah CI
GitHub untuk commit `main` yang sama berhasil.

## Tautan APK
https://app.bitrise.io/app/6227cd84-635c-46ed-b0da-f2e8a57b24e8/installable-artifacts/bda98ed9efbef058
## Tautan APK & Video Promo
- https://app.bitrise.io/app/6227cd84-635c-46ed-b0da-f2e8a57b24e8/installable-artifacts/bda98ed9efbef058/public-install-page/63d0c95fe2d94fbe4409f582f115f11c
- https://drive.google.com/file/d/1CU2LzJYUE0kouDhcLeNLfJvTlYyyj81m/view?usp=sharing


## AI Disclosure
<div align="justify">

####  AI Disclosure Modul Produk - Regina Gunadi
AI digunakan sebagai teman diskusi saat pengambilan keputusan desain, tutor serta teman debugging saat ada bagian tertentu atau error yang tidak dipahami.
Strategi pertanyaan yang diterapkan adalah:
1. Meminta penjelasan step by step tentang suatu hal atau dalam melakukan suatu hal yang kurang/tidak dipahami
2. Menjelaskan kondisi yang sedang dialami dan arah keputusan diri sendiri, lalu meminta pengecekan apakah keputusan tersebut tepat atau tidak.
3. Meminta penjelasan dari error yang muncul dan step by step cara mengatasinya bila error tersebut belum pernah ditemui sebelumnya.

#### Kekurangan AI:
Pada saat saya bertanya tentang bagaimana cara mengubah layout website di Figma yang belum auto layout menjadi layout mobile, AI memberikan beberapa rekomendasi plugin Figma. Namun saat plugin tersebut digunakan, hasil layout Figma kami menjadi berantakan sehingga pada akhirnya kami harus mengubahnya secara manual.

Untuk selengkapnya dapat dilihat di link berikut:

https://claude.ai/share/201294cc-bcf2-42ad-85d2-1e20956de8e3

https://claude.ai/share/f5d5de8d-7c37-4c97-9315-85aaecd0f62a

NB: Saat mencari informasi di Google, kadang saya juga bertanya ke mode AI, namun sepertinya hal tersebut tidak dapat terdokumentasi.

### AI Disclosure Modul User - Nurfadhil Kurniawan
<div align="justify">
Saya menggunakan Claude melalui Claude Code di VS Code untuk membantu mengerjakan modul User pada aplikasi mobile, mencakup halaman login dan register yang terhubung ke API DRF, navigasi setelah login, halaman Pengaturan Akun, serta pengenalan superuser sebagai admin. AI juga saya gunakan sebagai rekan diskusi untuk memahami alur autentikasi berbasis token, konfigurasi CORS, navigasi Flutter, dan perbaikan keamanan data di serializer Django.

Pada tahap awal, sebagian fitur (halaman login/register, CORS, dan Pengaturan Akun) ditulis langsung oleh AI, lalu saya tinjau dan uji melalui unit test serta pengujian manual di Chrome. Pada tahap berikutnya (redirect superuser ke menu admin dan penyesuaian Pengaturan Akun untuk admin), saya menulis kodenya sendiri, sedangkan AI menjelaskan bagian yang perlu diubah beserta alasannya dan memeriksa hasil perubahan saya. Seluruh keputusan fitur dan apa yang dimasukkan ke repositori tetap saya yang menentukan.

Rangkuman penggunaan AI dapat dilihat di link berikut:
<ul>
<li>https://claude.ai/artifact/H2xMyP2daK4XgvkcKPpur7</li>
</ul>

### AI Disclosure Modul Keranjang & Checkout - Athifah Mufidah
<div align="justify">
Saya menggunakan AI untuk membantu mengerjakan modul Keranjang Belanja (Cart) dan Checkout pada aplikasi mobile BhumiLestari, mencakup pembuatan kerangka UI Flutter, pemetaan alur API endpoint dari backend Django, serta penyesuaian struktur model data dan service di Flutter. AI juga saya gunakan sebagai rekan diskusi untuk menyelesaikan kendala konfigurasi environment Flutter, menyelaraskan kontrak API antara function-based views Django dengan Flutter, serta merancang integrasi fitur pemilihan produk, pengaturan jumlah item, penghapusan item, dan pembuatan pesanan.

Dalam praktiknya, saya tidak langsung menyalin mentah seluruh keluaran dari AI. Kode struktur HTML5 semantik dan kerangka awal widget Flutter yang dihasilkan AI hanya saya jadikan referensi fondasi, yang kemudian saya modifikasi secara mandiri agar sesuai dengan rancangan Figma dan konvensi kode proyek. Untuk bagian integrasi backend, AI membantu memetakan format serta JSON dari fungsi Django yang sudah tersedia agar alur penghubungan endpoint berjalan lebih terstruktur. Seluruh penyesuaian tampilan, pengujian fitur, serta keputusan akhir kode repositori tetap berada di bawah kendali dan validasi saya sendiri.

Rangkuman penggunaan AI dapat dilihat di link berikut:
<ul>
<li>https://chatgpt.com/share/6b195ed8-4ce4-83ec-8071-ccdedbf20847</li>
</ul>
</div>

### AI Disclosure Modul Chat - Alfarrel Ersya Balawa

AI yang digunakan adalah Gemini dan AI Overview Google Search. Tujuan penggunaannya adalah untuk membantu menyusun dokumentasi endpoint DRF modul Chat dan membantu implementasi modul Chat berbasis Flutter. Selain itu, AI juga digunakan sebagai rekan diskusi, debugging, audit integrasi backend Django, dan penyusunan unit dan widget test.

Strategi prompt yang digunakan adalah dengan tidak langsung mengcopy paste hasil dari AI sehingga kode yang diberikan oleh AI dapat dipelajari secara efektif, dan ditinjau secara detail. Strategi ini saya terapkan pada kode yang menurut saya tidak umum dan ilmunya cukup bernilai untuk menghabiskan waktu mengetik secara manual, sehingga ada beberapa bagian yang tidak menggunakan strategi tersebut.

https://share.gemini.google/3D83wYnza5YD
</div>
</div>

### AI Disclosure Modul Ulasan Toko - Sultan Noor Dafiq
<div align="justify">

Saya menggunakan ChatGPT dan Codex dari OpenAI untuk membantu pengembangan modul Ulasan Toko pada aplikasi mobile BhumiLestari. Penggunaannya mencakup implementasi antarmuka Flutter, integrasi API Django REST Framework, rating dan filter ulasan, unggah serta pratinjau foto dengan fitur zoom, pengelolaan ulasan pembeli, balasan penjual, dan moderasi laporan oleh admin. AI juga membantu penyesuaian navigasi berdasarkan peran, penyusunan pengujian otomatis, debugging, dan dokumentasi modul.

Selain modul utama, AI membantu pekerjaan integrasi yang berkaitan, seperti menghubungkan pesanan selesai dengan penulisan ulasan, mengintegrasikan data ulasan pada ringkasan seller dan laporan penjualan, menampilkan foto produk pesanan serta avatar akun/channel, dan menyiapkan konfigurasi CI, Bitrise, serta identitas aplikasi Android. Pekerjaan ini melengkapi modul yang dikerjakan anggota lain sesuai kebutuhan integrasi tim.

Strategi prompt yang saya gunakan adalah:

1. Menjelaskan perilaku fitur, pembagian akses guest, buyer, seller, dan admin, serta konteks kode dan endpoint yang digunakan.
2. Memberikan screenshot tampilan atau pesan error, lalu meminta analisis penyebab, penjelasan langkah perbaikan, dan revisi yang sesuai dengan rancangan Figma serta umpan balik saya.
3. Meminta pemeriksaan integrasi dan pengujian untuk kondisi berhasil, data kosong, kegagalan request, pembatasan akses, dan perubahan yang berpotensi menimbulkan regresi.

Sebagian implementasi dan tes dihasilkan serta direvisi langsung dengan bantuan AI. Saya mencoba hasil tampilan dan alur aplikasi melalui Chrome serta Android emulator/perangkat, memberikan koreksi berdasarkan hasil percobaan, dan menentukan penyesuaian yang diperlukan bersama tim. Hasil pengujian otomatis juga digunakan untuk memeriksa perubahan sebelum proses commit, pull request, dan peninjauan tim.

Keterbatasan yang saya temui adalah hasil antarmuka dari AI tidak selalu langsung sesuai dengan desain dan kebutuhan penggunaan, sehingga layout, navigasi, ukuran tombol, dan format rating perlu beberapa kali diperbaiki berdasarkan screenshot serta pengujian langsung. Selain itu, tes otomatis yang lulus tidak membuktikan bahwa APK terbaru sudah terpasang atau kode backend terbaru sudah ter-deploy di PWS; versi build dan deployment tetap perlu diperiksa secara terpisah.

Percakapan penggunaan AI dapat dilihat pada tautan berikut:
<ul>
<li><a href="https://chatgpt.com/s/cx_6b196eb2fa288191943f05e7db27d2c8">Percakapan pengembangan dan integrasi modul Ulasan Toko melalui ChatGPT/Codex</a></li>
</ul>

Dokumentasi implementasi dan cakupan pengujian dapat dilihat pada tautan berikut:
<ul>
<li><a href="docs/REVIEWS_MOBILE.md">Dokumentasi modul Ulasan Toko</a></li>
<li><a href="docs/REVIEWS_ROLE_TESTS.md">Pengujian ulasan untuk seluruh peran</a></li>
<li><a href="docs/REVIEWS_INTEGRATION_STATUS.md">Catatan integrasi ulasan dan modul terkait</a></li>
</ul>
</div>



