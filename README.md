# CleanGo Buleleng

**Aplikasi pemesanan jasa kebersihan on-demand terverifikasi untuk wilayah Buleleng.**

> “Bersih Terpercaya, Cepat dan Harga Mempesona.”

CleanGo menghubungkan pelanggan dengan mitra cleaner yang diverifikasi Admin. Aplikasi dibuat dengan Flutter untuk Android (minimum API 26), Supabase sebagai backend, dan SQLite untuk data lokal tertentu.

## Identitas Proyek

| Informasi | Keterangan |
|---|---|
| Kelompok / kelas | Kelompok CleanGo — Kelas 5A |
| Dosen pengampu | Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. |
| Teaching Assistant | Made Yuda Sadewa, S.Pd. |
| Repository | [dwibajaskara-sys/cleango_buleleng](https://github.com/dwibajaskara-sys/cleango_buleleng) |

| Anggota | NIM | GitHub |
|---|---:|---|
| I Kadek Dwi Bajaskara (Ketua) | 2415051068 | [@dwibajaskara-sys](https://github.com/dwibajaskara-sys) |
| Syaeful Darmawan | 2415051059 | [@Syaeful02](https://github.com/Syaeful02) |
| Ketut Rona Dino | 2415051108 | [@ketutronadino-wq](https://github.com/ketutronadino-wq) |

## Latar Belakang

Mahasiswa kost, pekerja, dan rumah tangga di Buleleng menghadapi kesulitan mencari jasa kebersihan yang terpercaya, cepat, dan transparan. Pemesanan melalui telepon atau WhatsApp dapat membuat jadwal dan harga kurang pasti, sementara verifikasi petugas dan bukti pekerjaan belum terkelola. Mitra cleaner lokal juga membutuhkan saluran promosi dan pengelolaan pesanan yang lebih rapi.

CleanGo menangani kebutuhan tersebut melalui verifikasi mitra oleh Admin, estimasi harga sebelum konfirmasi, dan dokumentasi foto sebelum/sesudah pekerjaan.

## Fitur Utama per Peran

### Pelanggan

- Mendaftar, melihat katalog layanan dan add-on, lalu mengirim order dengan alamat, pin GPS, foto lokasi, jadwal, dan catatan.
- Melihat estimasi harga dan batas maksimal biaya jarak sebelum mengonfirmasi order.
- Memantau status order, menyetujui atau menolak biaya tambahan, dan mengajukan komplain sesuai jendela waktunya.
- Membayar dengan COD atau transfer manual langsung ke rekening mitra; bukti transfer wajib diunggah.
- Memberi rating 1–5 dan ulasan setelah order selesai, serta melihat riwayat order.

### Mitra Cleaner

- Mendaftar dengan dokumen identitas, foto diri, keahlian, area layanan, dan rekening/e-wallet penerima.
- Menunggu persetujuan Admin sebelum dapat mengambil order; mitra terverifikasi dapat mengatur status online/offline.
- Mengambil order secara atomik, mengirim lokasi GPS saat mengambil, dan memperbarui status pengerjaan.
- Mengunggah foto sebelum/sesudah pekerjaan dengan watermark waktu server dan kode order.
- Mengajukan biaya tambahan sesuai batas dan persetujuan pelanggan, mengonfirmasi pembayaran, serta melihat pendapatan, rating, dan riwayat.

### Admin

- Memeriksa dan menyetujui atau menolak dokumen mitra; alasan penolakan wajib diberikan.
- Menangguhkan atau mengaktifkan kembali mitra.
- Mengelola layanan, tarif, dan add-on, serta memantau transaksi, komplain, dan catatan pembatalan mitra.

Pembayaran gateway, chat real-time, push notification FCM, live GPS tracking, dan aplikasi iOS tidak termasuk ruang lingkup versi ini.

## Arsitektur dan Fitur Perangkat

Alur lapisan aplikasi:

```text
Screen → Provider (ChangeNotifier) → Repository → Data Source (Supabase / SQLite)
```

- **Supabase:** Auth, PostgreSQL, Storage, Row Level Security (RLS), dan RPC.
- **SQLite:** draft order dan cache riwayat.
- **Kamera:** foto lokasi, dokumen mitra, bukti kerja, bukti transfer, dan foto profil.
- **GPS:** pin alamat, pemeriksaan radius, lokasi mitra saat mengambil order, dan snapshot lokasi.
- **Peta:** OpenStreetMap melalui `flutter_map` dan `latlong2`.
- **Notifikasi:** notifikasi lokal dengan polling Supabase saat aplikasi berjalan.
- **Konektivitas:** informasi keadaan offline dan pembatasan pengiriman saat offline.

Tabel Supabase menggunakan RLS. Dokumen dan foto sensitif disimpan privat dan diakses melalui signed URL.

## Alur Order dan Status

1. Pelanggan memilih layanan, mengisi form order, lalu melihat estimasi dan mengonfirmasi.
2. Order berstatus `menunggu_mitra` ditampilkan kepada mitra yang online dan terverifikasi. Pengambilan order dilakukan secara atomik untuk mencegah double-order.
3. Saat mitra mengambil order, lokasi GPS dikirim dan biaya jarak dihitung. Mitra kemudian menuju lokasi, mengunggah foto sebelum, mengerjakan layanan, lalu mengunggah foto sesudah.
4. Jika diperlukan, mitra dapat mengajukan biaya tambahan; pelanggan harus menyetujuinya sebelum proses pembayaran.
5. Setelah pekerjaan selesai, order masuk ke `menunggu_pembayaran`. Pelanggan membayar COD atau transfer manual; setelah pembayaran dikonfirmasi, order menjadi `selesai`.
6. Pelanggan dapat memberi rating dan melihat order di riwayat. Komplain ditangani Admin.

Status utama:

```text
draft (SQLite saja) → menunggu_mitra → diambil_mitra → menuju_lokasi
→ dikerjakan → menunggu_pembayaran → selesai
Cabang: dibatalkan_pelanggan | kedaluwarsa | dispute
```

`draft` hanya disimpan lokal. Pembatalan oleh mitra bukan status tersimpan: order dikembalikan ke `menunggu_mitra` dan dicatat di riwayat status serta log pembatalan mitra. `dispute` ditetapkan Admin melalui penanganan komplain.

## Aturan Harga dan Biaya Jarak

- **Estimasi:** `(tarif dasar × faktor satuan) + add-on terpilih`.
- Faktor satuan: `per_order` = 1, `per_m2` = luas, dan `per_jam` = durasi.
- **Biaya jarak final** dihitung server saat mitra mengambil order, berdasarkan jarak garis lurus dari lokasi GPS mitra ke pin pelanggan. Jarak dibulatkan ke atas ke kilometer penuh; 3 km pertama gratis, lalu Rp2.000 per km berikutnya, maksimal Rp20.000 (nilai batas di `app_settings` dapat diubah).
- Batas radius order adalah 10 km dari titik pusat Kampus Undiksha, Jl. Udayana No. 11, Singaraja. Titik pusat hanya untuk pemeriksaan radius, bukan untuk menghitung biaya jarak.
- **Harga final:** estimasi + biaya jarak + biaya tambahan (hanya jika disetujui pelanggan). Total maksimal sebelum mitra mengambil order adalah estimasi + batas biaya jarak.
- Tarif layanan awal bersifat dummy dan dapat diubah Admin. Transfer manual dilakukan langsung ke mitra tanpa komisi platform.

## Daftar Screen

| No. | Screen | Peran |
|---:|---|---|
| 1 | Splash + Cek Sesi | Semua |
| 2 | Login | Semua |
| 3 | Register Pelanggan | Pelanggan |
| 4 | Register Mitra + Upload Dokumen | Mitra |
| 5 | Lupa Password | Semua |
| 6 | Home Pelanggan | Pelanggan |
| 7 | Detail Layanan | Pelanggan |
| 8 | Form Order + Pin GPS + Upload Foto | Pelanggan |
| 9 | Ringkasan Estimasi Harga | Pelanggan |
| 10 | Timeline Status Order | Pelanggan |
| 11 | Pembayaran COD / Transfer + Upload Bukti | Pelanggan |
| 12 | Rating & Ulasan | Pelanggan |
| 13 | Riwayat Order Pelanggan | Pelanggan |
| 14 | Dashboard Mitra | Mitra |
| 15 | Detail Order Mitra + Ambil Order | Mitra |
| 16 | Halaman Kerja: Upload Sebelum/Sesudah | Mitra |
| 17 | Ajukan Biaya Tambahan | Mitra |
| 18 | Pendapatan, Rating & Riwayat Mitra | Mitra |
| 19 | Admin: Verifikasi Mitra | Admin |
| 20 | Admin: Kelola Layanan & Tarif | Admin |
| 21 | Admin: Monitoring Transaksi & Komplain | Admin |
| 22 | Profil & Pengaturan | Semua |

## Prasyarat dan Menjalankan Aplikasi

Prasyarat: Flutter SDK, Chrome untuk perintah run di bawah, dan project Supabase yang sudah dikonfigurasi. Untuk APK Android, gunakan perangkat/emulator Android API 26 atau lebih baru.

1. Pasang dependency:

   ```bash
   flutter pub get
   ```

2. Salin file contoh konfigurasi ke file lokal:

   ```powershell
   Copy-Item dart_defines.example.json dart_defines.json
   ```

3. Isi URL Supabase dan anon key pada `dart_defines.json` lokal. Jangan masukkan `service_role` key.
4. Jalankan aplikasi di Chrome:

   ```bash
   flutter run -d chrome --dart-define-from-file=dart_defines.json
   ```

### Akun Demo

Email demo yang digunakan:

- Pelanggan: `demo.pelanggan@example.com`
- Mitra: `demo.mitra@example.com`
- Admin: `demo.admin@example.com`

Buat user Auth melalui Supabase Dashboard → **Authentication → Users → Add user**, lalu jalankan `supabase/seed_demo.sql` di SQL Editor untuk menyiapkan profil demo. Password ditetapkan di Dashboard dan nilai untuk panel auto-fill debug diatur pada `DEMO_*_PASSWORD` di `dart_defines.json` lokal. File lokal berisi kredensial tidak boleh di-commit. Panel akun demo hanya ditampilkan pada mode debug.

## Build APK Release

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=dart_defines.json
```

`service_role` key tidak boleh dimasukkan ke aplikasi, repository, atau file konfigurasi aplikasi. Gunakan hanya konfigurasi yang sesuai untuk aplikasi klien dan simpan file lokal berisi konfigurasi secara aman.

## Struktur Folder

```text
lib/
├── core/       # konfigurasi, theme, routing, widget, utilitas, notifikasi, SQLite
├── features/   # auth, customer, mitra, dan admin
└── models/     # model data aplikasi
supabase/
├── migrations/ # skema, fungsi, view, dan kebijakan
├── seed.sql
└── seed_demo.sql
```

## Dokumentasi

| Dokumen | Keterangan |
|---|---|
| [PRD](docs/PRD.md) | Latar belakang, kebutuhan produk, pengguna, dan ruang lingkup |
| [Arsitektur](docs/ARCHITECTURE.md) | Arsitektur, database, RLS, alur, state machine, dan 22 screen |
| [Database](docs/DATABASE.md) | Tabel, peran, RPC, status, harga, storage, dan pola query |
| [Design System](docs/DESIGN_SYSTEM.md) | Branding, tema, komponen, token, dan aksesibilitas |
| [Tasks](docs/TASKS.md) | Pembagian tugas dan status |
| [Rencana Kerja](docs/RENCANA_KERJA.md) | Jadwal dan checkpoint |
| [Form Rancangan](docs/FORM_RANCANGAN.md) | Salinan Form 1–6 worksheet |
| [Ide Awal](docs/input/ide.md) | Catatan ide awal |
| [AI-log](docs/ai-log/) | Catatan penggunaan AI per anggota |
| [AGENTS.md](AGENTS.md) | Aturan kerja dan kolaborasi proyek |

## Kontribusi

- Baca `AGENTS.md` dan task terkait sebelum bekerja; ikuti pembagian kepemilikan file di `docs/TASKS.md`.
- Gunakan branch `feat/<modul>-<nama>` atau `fix/<modul>-<nama>`. Satu PR untuk satu fitur/screen; jangan push langsung ke `main`.
- Stage file secara eksplisit, periksa staged diff agar tidak ada secret, dan gunakan format commit `<tipe>(<ID task>): <ringkasan>`.
- Setelah task, perbarui status task dan tambahkan entri AI-log. Bagian **Verifikasi Mahasiswa** diisi oleh mahasiswa.

## Lisensi dan Atribusi

Repository ini belum mencantumkan file lisensi. Peta menggunakan OpenStreetMap melalui `flutter_map`; pertahankan atribusi sumber peta yang sesuai saat aplikasi menampilkannya.

## Tautan Pengumpulan

- APK rilis v1.0.0: [CleanGo Buleleng di GitHub Releases](https://github.com/dwibajaskara-sys/cleango_buleleng/releases/tag/v1.0.0)
- Folder pengumpulan (APK, video demo, aset, dokumen Markdown, dan berkas pendukung): [Google Drive](https://drive.google.com/drive/u/2/folders/1gJbaiYoJODZcPtlA420OJTtNXyZ98l8r)
