# ARCHITECTURE.md — CleanGo Buleleng
**Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi**

| | |
|---|---|
| Versi | 1.3 (sinkron dengan `PRD.md` v1.3) |
| Terakhir diperbarui | 17 Desember 2026 |

> Dokumen ini disepakati seluruh anggota **sebelum coding dimulai**. Semua keputusan
> teknis di sini mengikat agar kode tetap seragam ketika 3 orang bekerja paralel
> dengan AI di laptop masing-masing.
>
> **Pembagian tugas dan jadwal TIDAK ada di dokumen ini** — lihat `docs/TASKS.md`
> dan `docs/RENCANA_KERJA.md`.
>
> Jika dokumen ini bentrok dengan `PRD.md`, **PRD menang**. Perbaiki dokumen ini.

---

## 1. Ringkasan Sistem

| Aspek | Keputusan |
|---|---|
| Platform | Flutter (Android, target APK, minimum API 26 / Android 8) |
| State Management | Provider (`ChangeNotifier`) |
| Arsitektur | **Screen – Provider – Repository – Data Source** |
| Backend | Supabase (Auth, Postgres, Storage, RLS, RPC/fungsi SQL) |
| Database Lokal | SQLite (`sqflite`) untuk **draft order** dan **cache riwayat** |
| Auth | Supabase Auth (email/password) + tabel `profiles` untuk role |
| Peran | `pelanggan`, `mitra`, `admin` (satu akun = satu peran) |
| Kamera | `image_picker` (sumber kamera) — foto lokasi, bukti sebelum/sesudah, KTP, bukti transfer |
| GPS | `geolocator` (pin alamat order, cek radius, lokasi mitra saat ambil order untuk biaya jarak, snapshot lokasi mitra) |
| Peta | `flutter_map` (OpenStreetMap) + `latlong2` — tanpa API key rahasia; fallback tombol "Buka di Google Maps" |
| Notifikasi | `flutter_local_notifications` + **polling** Supabase (hanya saat app berjalan) |
| Konektivitas | `connectivity_plus` (banner offline, nonaktifkan tombol kirim saat offline) |
| Keamanan | RLS Supabase, storage private + signed URL, `--dart-define`, `.gitignore` |
| Pembayaran | COD & transfer manual langsung ke rekening mitra + upload bukti (tanpa gateway, tanpa komisi) |
| Tracking | Timeline status + snapshot GPS saat `menuju_lokasi` (bukan live streaming) |
| Wilayah | Radius maks. 10 km dari titik pusat **Kampus Undiksha Singaraja** (batas area layanan). **Biaya jarak dihitung dari lokasi mitra** ke pelanggan |

---

## 2. Alur Utama Aplikasi (End-to-End)

**Auth & verifikasi**
1. Pelanggan daftar (Screen 3). Mitra daftar + upload KTP/KTM, foto diri, keahlian, area, rekening (Screen 4). Admin = 1 akun seed.
2. Mitra berstatus `menunggu` hanya melihat layar "Menunggu verifikasi" (state di Screen 14). Admin approve/reject di Screen 19 (alasan wajib bila ditolak).

**Order & pengerjaan**
3. Pelanggan pilih layanan (6–7), isi form + pin GPS + foto lokasi + jadwal (8), lihat estimasi (9), konfirmasi → `menunggu_mitra`.
4. Order tampil di daftar mitra online & terverifikasi (14) **tanpa alamat lengkap/no HP**. Mitra ambil secara atomik (15, aplikasi mengirim GPS mitra) → `diambil_mitra`; server menghitung `biaya_jarak` dari lokasi mitra; alamat lengkap, no HP, dan foto lokasi terbuka.
5. Mitra `menuju_lokasi` (snapshot GPS) → `dikerjakan` (foto sebelum) → foto sesudah (16). Bila perlu biaya tambahan: mitra ajukan (17) → pelanggan setujui/tolak (dialog di Screen 10).
6. Mitra tandai selesai → `menunggu_pembayaran`.

**Pembayaran & penutup**
7. Pelanggan bayar COD atau transfer + bukti (11). Mitra konfirmasi/verifikasi (15) → `selesai`.
8. Pelanggan beri rating (12), lihat riwayat (13). Komplain lewat dialog di Screen 10/13. Admin memonitor dan menanggapi (21).

---

## 3. Daftar Screen / Halaman Aktif (22 Halaman)

> Memenuhi syarat minimal 15 halaman aktif. Semua saling terhubung lewat navigasi.
> **PIC per screen ada di `docs/TASKS.md`**, bukan di sini.
> Fitur yang tidak punya screen sendiri dilipat ke screen yang ada (kolom Fungsi).

| No | Screen | Fungsi Utama | Peran |
|---|---|---|---|
| 1 | Splash + Cek Sesi | Cek token & role, arahkan ke home sesuai role | Semua |
| 2 | Login | Validasi email/password | Semua |
| 3 | Register Pelanggan | Form validasi data pelanggan + checkbox S&K | Pelanggan |
| 4 | Register Mitra + Upload Dokumen | Form + kamera (KTP/foto diri) + keahlian, area, rekening; **kirim ulang dokumen bila ditolak** | Mitra |
| 5 | Lupa Password | Kirim reset email | Semua |
| 6 | Home Pelanggan | Katalog layanan aktif | Pelanggan |
| 7 | Detail Layanan | Info layanan, tarif, deskripsi, add-on | Pelanggan |
| 8 | Form Order + Pin GPS + Upload Foto | Alamat, jadwal, catatan, foto, pin GPS, **draft SQLite**, validasi radius & jadwal | Pelanggan |
| 9 | Ringkasan Estimasi Harga | Harga pokok + add-on, **batas maks. biaya jarak** (final dihitung setelah mitra mengambil order), total maksimal, tombol konfirmasi | Pelanggan |
| 10 | Timeline Status Order | Timeline + loading/empty/error/retry, **rating mitra** (setelah diambil), **dialog persetujuan biaya tambahan**, **dialog ajukan komplain**, tombol batal | Pelanggan |
| 11 | Pembayaran COD / Transfer + Upload Bukti | Pilih metode, tampilkan rekening mitra, upload bukti | Pelanggan |
| 12 | Rating & Ulasan | Bintang 1–5 + komentar (sekali) | Pelanggan |
| 13 | Riwayat Order Pelanggan | Filter status + cache SQLite + banner offline | Pelanggan |
| 14 | Dashboard Mitra (Online/Offline) | Toggle online + daftar order masuk (`orders_public`) + **state "Menunggu verifikasi"/"Ditolak" (+alasan Admin)/"Ditangguhkan"** | Mitra |
| 15 | Detail Order Mitra + Ambil Order | Ambil atomik (kirim GPS mitra), ubah status, **konfirmasi COD / verifikasi bukti transfer**, batalkan (dengan alasan) | Mitra |
| 16 | Halaman Kerja: Upload Sebelum/Sesudah | Kamera + watermark waktu & kode order | Mitra |
| 17 | Ajukan Biaya Tambahan | Form + alasan (maks. 50% estimasi) | Mitra |
| 18 | Pendapatan, Rating & Riwayat Mitra | Tab: ringkasan pendapatan, rating, riwayat order | Mitra |
| 19 | Admin: Verifikasi Mitra | Approve/reject (+alasan), lihat dokumen, suspend/aktifkan | Admin |
| 20 | Admin: Kelola Layanan & Tarif | CRUD layanan + add-on | Admin |
| 21 | Admin: Monitoring Transaksi & Komplain | Filter, detail, tanggapi komplain, lihat catatan pembatalan mitra | Admin |
| 22 | Profil & Pengaturan | Edit profil, logout, S&K & kebijakan privasi singkat | Semua |

### 3.1 Spesifikasi Form Order (Screen 8)

> Batas angka di bawah adalah keputusan v1.3; ubah lewat PRD bila perlu.

| Field | Aturan |
|---|---|
| Layanan & add-on | Terbawa dari Screen 7. Add-on opsional (checkbox, hanya `aktif = true`) |
| Alamat | Wajib, 10–200 karakter |
| Kecamatan | Wajib; dikirim terpisah sebagai `p_kecamatan` ke RPC `buat_order` |
| Pin GPS | Wajib. Terisi dari GPS perangkat, dapat digeser dengan mengetuk peta (`flutter_map`). GPS ditolak/mati → dialog "Aktifkan lokasi" + tombol buka pengaturan; pin tetap bisa diatur manual lewat peta |
| Radius | Jarak ke titik pusat > 10 km → pesan "Lokasi di luar jangkauan layanan (maks. 10 km dari Kampus Undiksha Singaraja)" dan tombol lanjut nonaktif |
| Foto lokasi | Wajib 1 foto (kamera) |
| Jadwal | Tanggal + jam. Min. sekarang + 2 jam, maks. sekarang + 7 hari |
| Luas (m²) | Hanya layanan `per_m2`. Wajib, bilangan bulat 1–500 |
| Durasi (jam) | Hanya layanan `per_jam`. Wajib, bilangan bulat 1–8 |
| Catatan | Opsional, maks. 200 karakter |
| Draft | Tersimpan ke SQLite setiap perubahan (skema di §10); dihapus setelah order terkirim |
| Offline | Tombol kirim nonaktif, banner offline tampil |

---

## 4. Struktur Folder

```text
lib/
├── main.dart
├── app.dart                          # MaterialApp, MultiProvider, routing, theme
├── core/
│   ├── config/
│   │   ├── env.dart                  # baca --dart-define
│   │   └── supabase_client.dart      # inisialisasi Supabase
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_spacing.dart
│   │   ├── app_typography.dart
│   │   └── app_theme.dart
│   ├── routing/
│   │   └── app_router.dart           # named routes + role guard
│   ├── widgets/                      # 13 widget reusable (DESIGN_SYSTEM §8)
│   │   ├── loading_state.dart
│   │   ├── empty_state.dart
│   │   ├── error_state.dart          # + tombol "Coba Lagi"
│   │   ├── offline_banner.dart
│   │   ├── status_badge.dart
│   │   ├── order_card.dart
│   │   ├── app_button.dart
│   │   ├── app_text_field.dart
│   │   ├── app_dialog.dart
│   │   ├── app_bottom_sheet.dart
│   │   ├── app_snackbar.dart
│   │   ├── refresh_button.dart
│   │   └── role_badge.dart
│   ├── utils/
│   │   ├── formatters.dart
│   │   ├── validators.dart
│   │   ├── price_calculator.dart     # rumus estimasi (bagian 8)
│   │   └── image_watermark.dart
│   ├── notif/
│   │   └── notification_service.dart # local notification + polling
│   └── local_db/
│       ├── database_helper.dart      # sqflite (buka DB, buat tabel)
│       ├── draft_dao.dart            # draft order
│       └── history_cache_dao.dart    # cache riwayat
├── features/
│   ├── auth/        (screen/, provider/, repository/)
│   ├── customer/    (home/, order/, payment/, rating/, history/, provider/, repository/)
│   ├── mitra/       (dashboard/, order/, work/, earnings/, provider/, repository/)
│   └── admin/       (verify_mitra/, services/, monitoring/, provider/, repository/)
└── models/
    ├── profile.dart
    ├── service.dart
    ├── service_addon.dart
    ├── order.dart
    ├── order_public.dart             # view orders_public
    ├── order_addon.dart
    ├── order_status_history.dart
    ├── order_history_entry.dart     # cache entry: order Supabase atau ringkasan offline
    ├── draft_order.dart             # draft lokal SQLite
    ├── payment.dart
    ├── rating.dart
    ├── complaint.dart
    ├── mitra_document.dart
    ├── mitra_public.dart             # view mitra_public
    ├── mitra_cancel_log.dart
    └── app_setting.dart

supabase/
├── migrations/                       # skema, RLS, view, fungsi (di-commit)
└── seed.sql                          # layanan, add-on, app_settings (tanpa secret)
```

**Konvensi wajib:**
- Setiap fitur wajib punya **Screen → Provider → Repository → Data Source (Supabase / SQLite)**. Widget tidak boleh memanggil Supabase langsung.
- Semua screen wajib menangani **loading, empty, error+retry**.
- Semua form wajib **validasi** (validator di `core/utils/validators.dart`).
- File inti bersama (`models/`, `core/`, `supabase/`, `pubspec.yaml`, `android/`) hanya diubah lewat PIC yang tertulis di `docs/TASKS.md`. Pengecualian: menambah satu baris route di `app_router.dart` dan satu `ChangeNotifierProvider` di `app.dart` untuk fitur milik sendiri, di dalam PR fitur itu.

---

## 5. Skema Tabel Database Supabase

> Semua tabel **RLS aktif**. Nilai `text` bertanda "enum" dijaga dengan `CHECK` constraint.

### 5.1 `profiles`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | = `auth.users.id` |
| role | text | enum: `pelanggan` / `mitra` / `admin` |
| nama | text | |
| no_hp | text | |
| email | text | |
| alamat_default | text | opsional |
| foto_profil_url | text | |
| is_verified | boolean | khusus mitra, default false |
| is_online | boolean | khusus mitra, default false |
| is_suspended | boolean | khusus mitra, default false |
| area_layanan | text | khusus mitra (kecamatan, teks bebas) |
| rekening_bank | text | khusus mitra (bank/e-wallet), **wajib** saat register mitra |
| rekening_no | text | khusus mitra |
| rekening_nama | text | khusus mitra (atas nama) |
| rating_rata | numeric | cache rating mitra (diisi trigger dari `ratings`) |
| created_at | timestamptz | |

### 5.2 `mitra_documents`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| mitra_id | uuid FK → profiles.id | |
| foto_ktp_url | text | storage private |
| foto_diri_url | text | storage private |
| keahlian | text | |
| status | text | enum: `menunggu` / `approved` / `rejected` |
| catatan_admin | text | **wajib** bila `rejected` |
| created_at | timestamptz | |

> `approved` → `profiles.is_verified = true`. Suspend memakai `profiles.is_suspended`.
> Mitra yang `rejected` boleh **mengirim ulang**: insert baris `mitra_documents` baru (status `menunggu`); Admin menilai baris terbaru. Screen 14 menampilkan status dan `catatan_admin` dari baris terbaru.

### 5.3 `services`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| nama | text | mis. "Bersih Kost", "Deep Cleaning" |
| deskripsi | text | |
| tarif_dasar | numeric | |
| satuan | text | enum: `per_order` / `per_m2` / `per_jam` |
| aktif | boolean | |
| created_at | timestamptz | |

### 5.4 `service_addons`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| nama | text | mis. "Jendela", "Kulkas", "Oven", "Kamar mandi tambahan" |
| harga | numeric | |
| aktif | boolean | |

### 5.5 `orders`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| kode_order | text unique | `CG-YYYY-NNNN`, dibuat fungsi DB (bukan client) |
| pelanggan_id | uuid FK | |
| mitra_id | uuid FK nullable | |
| service_id | uuid FK | |
| alamat | text | sensitif (lihat RLS) |
| kecamatan | text | non-sensitif, tampil ke mitra sebelum ambil |
| lat, lng | numeric | pin GPS pelanggan, sensitif |
| jarak_pusat_km | numeric | jarak garis lurus pin pelanggan ke titik pusat; hanya untuk cek radius |
| jarak_mitra_km | numeric | jarak garis lurus mitra → pelanggan saat `ambil_order` (null sebelum diambil), dibulatkan ke atas saat menghitung biaya |
| foto_lokasi_url | text | storage, sensitif |
| jadwal | timestamptz | min. now+2 jam, maks. now+7 hari |
| catatan | text | |
| faktor_satuan | numeric | luas (m²) / durasi (jam) / 1 |
| estimasi_harga | numeric | harga pokok: tarif × faktor + add-on. Dihitung di form, dicek ulang di `buat_order` |
| biaya_jarak | numeric | default 0; diisi server saat `ambil_order` dari lokasi mitra (bagian 8); di-reset saat mitra batal |
| harga_final | numeric | = `estimasi_harga` + `biaya_jarak` + `biaya_tambahan` yang disetujui; default = `estimasi_harga` |
| biaya_tambahan | numeric | diajukan mitra |
| alasan_biaya | text | |
| biaya_diajukan_at | timestamptz | waktu pengajuan; dasar timeout persetujuan |
| persetujuan_biaya | text | enum: `tidak_ada` / `menunggu` / `disetujui` / `ditolak` |
| status | text | enum (lihat bagian 7) |
| kedaluwarsa_at | timestamptz | `min(waktu masuk menunggu_mitra + 30 menit, jadwal - 1 jam)`; dihitung ulang bila order kembali ke `menunggu_mitra` |
| mitra_lat, mitra_lng | numeric | GPS mitra: diisi saat `ambil_order`, diperbarui saat `menuju_lokasi` (snapshot) |
| mitra_snapshot_at | timestamptz | |
| foto_sebelum_url | text | |
| foto_sesudah_url | text | |
| created_at, updated_at | timestamptz | |

> Kolom pembayaran **tidak** ada di `orders`; sumber kebenaran pembayaran = tabel `payments`.

### 5.6 `order_addons`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK | |
| addon_id | uuid FK | |
| nama, harga | text, numeric | salinan saat order dibuat (harga tidak berubah bila Admin edit) |

### 5.7 `order_status_history`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK | |
| status | text | |
| oleh | uuid FK | |
| catatan | text | |
| created_at | timestamptz | |

### 5.8 `payments`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK | |
| metode | text | enum: `cod` / `transfer` |
| nominal | numeric | = `orders.harga_final` (sudah memuat biaya jarak dan biaya tambahan yang disetujui) |
| bukti_url | text | wajib untuk `transfer` |
| status | text | enum: `menunggu_verifikasi` / `lunas` / `ditolak` |
| alasan_tolak | text | |
| verified_by | uuid FK nullable | mitra (default) atau Admin |
| created_at | timestamptz | |

### 5.9 `ratings`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK **unique** | 1 order = 1 rating, tidak bisa diubah |
| pelanggan_id | uuid FK | |
| mitra_id | uuid FK | |
| bintang | int | 1–5 |
| ulasan | text | |
| created_at | timestamptz | |

### 5.10 `complaints`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK | |
| pelapor_id | uuid FK | |
| isi | text | |
| status | text | enum: `open` / `diproses` / `selesai` |
| tindakan_admin | text | enum: `ditolak` / `peringatan_mitra` / `suspend_mitra` / `koreksi_harga` / `dispute` |
| tanggapan_admin | text | |
| created_at | timestamptz | |

### 5.11 `mitra_cancel_log`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | uuid PK | |
| order_id | uuid FK | |
| mitra_id | uuid FK | |
| alasan | text | wajib |
| created_at | timestamptz | dilihat Admin (Screen 21), bukan skor otomatis |

### 5.12 `app_settings`
| key | value (default) | Keterangan |
|---|---|---|
| titik_pusat_lat | -8.1167 | Kampus Undiksha, Jl. Udayana No.11, Singaraja (hanya untuk batas radius) |
| titik_pusat_lng | 115.0908 | **verifikasi di Google Maps sebelum seed** |
| radius_max_km | 10 | |
| gratis_km | 3 | km pertama dari lokasi mitra yang tidak dikenai biaya |
| tarif_per_km | 2000 | |
| biaya_jarak_maks | 20000 | batas atas biaya jarak (asumsi awal) |
| batas_biaya_tambahan_persen | 50 | |
| kedaluwarsa_menit | 30 | |
| jadwal_min_jam | 2 | |
| persetujuan_biaya_menit | 30 | batas waktu pelanggan menjawab biaya tambahan |
| jadwal_maks_hari | 7 | |
| komplain_maks_hari | 3 | setelah `selesai` |

> Titik pusat = Kampus Undiksha **Jl. Udayana No.11** (kampus kota). Koordinat ±0,001° dari sumber peta publik; boleh diubah di `seed.sql` tanpa mengubah kode.

### 5.13 View & fungsi pendukung (di `supabase/migrations/`)
- **View `orders_public`**: kolom non-sensitif order `menunggu_mitra` (`id, kode_order, service_id, kecamatan, jarak_pusat_km, jadwal, estimasi_harga, status, kedaluwarsa_at`), tanpa alamat, lat/lng, no HP, foto lokasi. Hanya terbaca oleh mitra yang `is_verified`, `is_online`, dan bukan `is_suspended`; satu-satunya jalan mitra melihat order sebelum diambil.
- **View `mitra_public`**: `nama, foto_profil_url, rating_rata`; plus `no_hp` dan `rekening_*` hanya untuk mitra yang memegang order milik pemanggil.
- **RPC**: daftar lengkap, parameter, dan efeknya ada di bagian 5.14.
- **Trigger**: validasi transisi status, hitung `rating_rata`, isi `order_status_history`, dan `handle_new_user` (saat akun Auth dibuat, membuat baris `profiles`; `role` dipaksa `pelanggan` atau `mitra`, `is_verified`/`is_suspended` = false; akun Admin dibuat manual di dashboard).

### 5.14 Kontrak RPC

Semua perubahan status order **hanya** lewat RPC di bawah (tanpa `UPDATE` langsung dari klien). Parameter diberi awalan `p_`.

| RPC | Pemanggil | Parameter | Efek | Ditolak bila |
|---|---|---|---|---|
| `buat_order` | pelanggan | service_id, alamat, kecamatan, lat, lng, foto_lokasi_url, jadwal, catatan, faktor_satuan, addon_ids[] | Insert order `menunggu_mitra`; isi `kode_order`, `jarak_pusat_km`, `estimasi_harga` (dihitung ulang), `kedaluwarsa_at`; salin add-on; catat history | jarak > 10 km; jadwal di luar 2 jam–7 hari; layanan/add-on nonaktif |
| `batalkan_order_pelanggan` | pelanggan | order_id | `menunggu_mitra` → `dibatalkan_pelanggan` | status bukan `menunggu_mitra` |
| `ambil_order` | mitra | order_id, lat, lng | Atomik (bagian 7 #1): → `diambil_mitra`, isi `mitra_lat/lng`, `jarak_mitra_km`, `biaya_jarak`, `harga_final` | hasil kosong (sudah diambil); mitra tidak verified/online atau suspended; lat/lng kosong |
| `ubah_status_order` | mitra pemilik | order_id, status_baru, lat?, lng?, catatan? | `diambil_mitra` → `menuju_lokasi` (simpan snapshot GPS); → `dikerjakan` (butuh `foto_sebelum_url`); → `menunggu_pembayaran` (butuh `foto_sesudah_url` dan `persetujuan_biaya` ≠ `menunggu`) | transisi di luar matriks; bukan mitra pemilik; syarat foto/persetujuan belum terpenuhi |
| `batalkan_order_mitra` | mitra pemilik | order_id, alasan | Aturan bagian 7 #7 | status bukan `diambil_mitra`/`menuju_lokasi`; alasan kosong |
| `ajukan_biaya_tambahan` | mitra pemilik | order_id, nominal, alasan | Isi `biaya_tambahan`, `alasan_biaya`, `biaya_diajukan_at`; `persetujuan_biaya = menunggu` | status bukan `dikerjakan`; nominal > 50% `estimasi_harga`; alasan kosong; sudah pernah diajukan |
| `putuskan_biaya_tambahan` | pelanggan | order_id, setuju | Disetujui: `harga_final += biaya_tambahan`. Ditolak: `biaya_tambahan = 0` | `persetujuan_biaya` ≠ `menunggu` |
| `konfirmasi_pembayaran` | mitra pemilik / Admin | payment_id, terima, alasan_tolak? | `payments` → `lunas` dan order → `selesai`; atau `ditolak` | status order ≠ `menunggu_pembayaran`; bukti transfer kosong (metode transfer) |
| `ajukan_komplain` | pelanggan | order_id, isi | Insert `complaints` (`open`) | di luar jendela `diambil_mitra` s.d. `selesai` + 3 hari |
| `tanggapi_komplain` | Admin | complaint_id, tindakan, tanggapan | Update komplain; tindakan `dispute` → order `dispute`; `suspend_mitra` → `is_suspended = true` | bukan Admin |
| `expire_stale_orders` | pengguna login | — | `menunggu_mitra` lewat `kedaluwarsa_at` → `kedaluwarsa`; `persetujuan_biaya = menunggu` lewat batas → `ditolak` | — |
| `server_time` | pengguna login | — | Mengembalikan waktu server (UTC; klien menampilkan WITA) untuk watermark | — |

Insert langsung lewat RLS (tanpa RPC): `payments` (pelanggan, status `menunggu_verifikasi`), `ratings` (sekali, setelah `selesai`), `mitra_documents`.

---

## 6. Row Level Security (RLS) per Peran

| Tabel | Pelanggan | Mitra | Admin |
|---|---|---|---|
| profiles | baca/edit milik sendiri; baca mitra order-nya lewat `mitra_public`; **insert hanya oleh trigger `handle_new_user`** | baca/edit milik sendiri (tidak bisa ubah `is_verified`/`is_suspended`) | baca semua; update `is_verified`, `is_suspended` |
| mitra_documents | tidak akses | insert & baca milik sendiri | baca semua, update `status` + `catatan_admin` |
| services, service_addons | baca yang `aktif=true` | baca yang `aktif=true` | full CRUD |
| orders | insert lewat `buat_order`; baca milik sendiri; **tanpa UPDATE langsung** (batal dan persetujuan biaya lewat RPC) | **tidak** baca tabel langsung sebelum ambil (pakai `orders_public`); setelah ambil: baca order miliknya; perubahan status/foto lewat RPC | baca semua |
| order_addons | insert saat order dibuat; baca milik sendiri | baca untuk order miliknya | baca semua |
| order_status_history | baca milik sendiri | baca untuk order miliknya | baca semua |
| payments | insert & baca milik sendiri | baca & konfirmasi/verifikasi untuk order miliknya | baca & verifikasi semua |
| ratings | insert sekali setelah `selesai` | baca miliknya | baca semua |
| complaints | insert lewat `ajukan_komplain` (jendela `diambil_mitra` s.d. `selesai` + 3 hari); baca milik sendiri | baca terkait order-nya | baca & tanggapi semua |
| mitra_cancel_log | tidak akses | insert lewat `batalkan_order_mitra`; baca milik sendiri | baca semua |
| app_settings | baca | baca | baca; update lewat SQL/dashboard |

> Semua policy RLS ditulis di `supabase/migrations/` dan di-commit agar bisa direview dosen/TA.
> Policy storage (bagian 9) ikut ditulis di migrasi: `mitra-docs` insert/baca pemilik + baca Admin; `order-photos` baca pelanggan pemilik order dan mitra pemilik order (mitra hanya setelah `diambil_mitra`) + Admin; `payment-proofs` pelanggan pemilik, mitra order tsb, Admin; `avatars` baca publik, tulis pemilik.

---

## 7. State Machine Status Order

Status yang **disimpan di Supabase** (`CHECK` pada `orders.status`):

```text
menunggu_mitra, diambil_mitra, menuju_lokasi, dikerjakan,
menunggu_pembayaran, selesai,
dibatalkan_pelanggan, kedaluwarsa, dispute
```

`draft` **hanya ada di SQLite** (client-side) dan tidak pernah masuk tabel `orders`.
`dibatalkan_mitra` **bukan status tersimpan**: itu aksi yang mengembalikan order ke
`menunggu_mitra` dan dicatat di `order_status_history` + `mitra_cancel_log`.

```text
[draft: SQLite saja]
  └─> menunggu_mitra
        ├─> diambil_mitra
        │     ├─> menuju_lokasi
        │     │     ├─> dikerjakan
        │     │     │     └─> menunggu_pembayaran
        │     │     │           ├─> selesai            (pembayaran lunas)
        │     │     │           └─> dispute            (komplain diproses Admin)
        │     │     └─> [mitra batal] -> kembali ke menunggu_mitra
        │     └─> [mitra batal] -> kembali ke menunggu_mitra
        ├─> dibatalkan_pelanggan   (hanya selama menunggu_mitra)
        └─> kedaluwarsa            (lewat kedaluwarsa_at tanpa mitra)
[diambil_mitra … selesai] ──> dispute   (hanya ditetapkan Admin lewat tindakan komplain `dispute`; komplain terbuka sampai 3 hari setelah selesai)
```

**Transisi ilegal ditolak di level database** (trigger/constraint + RPC di bagian 5.14), bukan hanya di UI.

### Aturan Bisnis Wajib
1. **Anti double-order (atomik)** — dijalankan di RPC `ambil_order` (parameter `p_lat`, `p_lng` = GPS mitra):
   ```sql
   update orders
   set mitra_id = auth.uid(), status = 'diambil_mitra',
       mitra_lat = :p_lat, mitra_lng = :p_lng, mitra_snapshot_at = now(),
       jarak_mitra_km = :jarak_km,          -- haversine(lat/lng order, p_lat/p_lng)
       biaya_jarak = :biaya_jarak,          -- rumus bagian 8
       harga_final = estimasi_harga + :biaya_jarak,
       updated_at = now()
   where id = :order_id and status = 'menunggu_mitra' and mitra_id is null
   returning *;
   ```
   Jika baris yang dikembalikan kosong → tampilkan "Order sudah diambil mitra lain".
2. Mitra hanya bisa mengambil order jika `is_verified = true`, `is_online = true`, **dan** `is_suspended = false`, serta GPS tersedia (lat/lng wajib dikirim).
3. **Harga final** = `estimasi_harga` + `biaya_jarak` (diisi saat `ambil_order`) + `biaya_tambahan` **hanya bila disetujui**. Biaya tambahan: diajukan 1× per order saat `dikerjakan`, alasan wajib, maks. 50% `estimasi_harga`, wajib diputuskan pelanggan sebelum `menunggu_pembayaran`. Ditolak, atau tidak dijawab dalam `persetujuan_biaya_menit` (30 menit, otomatis ditolak oleh `expire_stale_orders`) → tanpa biaya tambahan.
4. **Pembayaran:** COD dikonfirmasi mitra; transfer manual: pelanggan upload bukti → mitra verifikasi (Admin bila sengketa). `payments.status = lunas` → order `selesai`.
5. **Rating:** hanya pelanggan, sekali per order, hanya setelah `selesai`, tidak bisa diubah.
6. **Pembatalan pelanggan:** hanya selama `menunggu_mitra` (dan draft lokal). Setelah `diambil_mitra` tidak bisa batal; ajukan komplain (terbuka sejak `diambil_mitra`, aturan 9).
7. **Pembatalan mitra:** hanya pada `diambil_mitra` atau `menuju_lokasi` (sebelum kerja dimulai), alasan wajib → order kembali ke `menunggu_mitra`, tercatat di `mitra_cancel_log`. RPC mengosongkan `mitra_id`, `mitra_lat/lng`, `mitra_snapshot_at`, `jarak_mitra_km`, mengembalikan `biaya_jarak = 0` dan `harga_final = estimasi_harga`, lalu menghitung ulang `kedaluwarsa_at` dari sekarang; bila hasilnya sudah lewat, order langsung `kedaluwarsa`. Setelah `dikerjakan` tidak bisa batal (selesaikan, atau lapor Admin).
8. **Kedaluwarsa:** fungsi `expire_stale_orders()` mengubah order `menunggu_mitra` yang lewat `kedaluwarsa_at` menjadi `kedaluwarsa`. Tanpa cron: dipanggil di setiap siklus polling (dashboard mitra & timeline pelanggan). `expire_stale_orders()` juga menolak otomatis `persetujuan_biaya = menunggu` yang melewati batas waktu (aturan 3).
9. **Komplain:** sejak `diambil_mitra` s.d. 3 hari setelah `selesai`. Mengajukan komplain tidak mengubah status order; status `dispute` hanya ditetapkan Admin lewat `tanggapi_komplain`.
10. **Bukti foto:** pindah ke `dikerjakan` butuh `foto_sebelum_url` terisi; pindah ke `menunggu_pembayaran` butuh `foto_sesudah_url` terisi (dicek di `ubah_status_order`).

---

## 8. Rumus Estimasi & Biaya Jarak (Transparan)

```text
estimasi_harga = (tarif_dasar × faktor_satuan) + Σ add-on terpilih
                 → dihitung di klien (Screen 9), dicek ulang di RPC buat_order

biaya_jarak    = min( biaya_jarak_maks,
                      max(0, ceil(jarak_mitra_km) − gratis_km) × tarif_per_km )
                 → dihitung di server saat RPC ambil_order

harga_final    = estimasi_harga + biaya_jarak + biaya_tambahan (hanya bila disetujui)
```

- `faktor_satuan`: `per_order` → 1; `per_m2` → luas (input); `per_jam` → durasi (input).
- `jarak_mitra_km` = jarak **garis lurus** antara GPS mitra (dikirim saat "Ambil Order") dan pin GPS pelanggan, dihitung dengan rumus haversine di fungsi SQL (tanpa PostGIS). Bukan jarak rute jalan; jelaskan di UI.
- **Pembulatan:** `ceil(jarak_mitra_km)` ke km penuh (5,43 km → 6 km). 3 km pertama gratis, Rp2.000 per km berikutnya, maks. `biaya_jarak_maks` (Rp20.000).
- `jarak_pusat_km` (pin pelanggan ke titik pusat, `Geolocator.distanceBetween` di klien) **hanya** dipakai untuk batas radius: `> radius_max_km` (10 km) ditolak di form dan dicek ulang di `buat_order`.
- `core/utils/price_calculator.dart` hanya menghitung `estimasi_harga` dan total maksimal (`estimasi_harga + biaya_jarak_maks`) untuk **Screen 9**. `biaya_jarak` final selalu dari server dan tampil di Timeline (Screen 10) setelah order diambil.
- Contoh: estimasi Rp90.000, mitra 5,43 km → 6 km → Rp6.000 → `harga_final` Rp96.000; Screen 9 menampilkan total maksimal Rp110.000.

---

## 9. Storage & Foto

| Bucket | Isi | Akses |
|---|---|---|
| `mitra-docs` | KTP, foto diri mitra | private, signed URL, hanya Admin & pemilik |
| `order-photos` | foto lokasi, sebelum, sesudah | private, signed URL, akses sesuai order; pengunggah dapat menghapus unggahan miliknya |
| `payment-proofs` | bukti transfer | private, signed URL |
| `avatars` | foto profil | public read |

**Aturan watermark:** foto sebelum/sesudah diberi watermark teks **waktu + kode order** di sisi klien (`core/utils/image_watermark.dart`) sebelum diunggah. Waktu yang dicetak diambil dari RPC `server_time` (dikonversi ke WITA), bukan jam perangkat. Logo tidak dipakai. Cukup **1 foto per jenis**.

---

## 10. Offline & Sinkronisasi

- **Draft order** (Screen 8) disimpan ke SQLite setiap perubahan input dan tetap ada saat app ditutup.
- **Riwayat order** pelanggan (Screen 13) di-cache ke SQLite agar tetap dapat dilihat saat offline.
- Mengirim order, upload foto, dan pembayaran **memerlukan koneksi**. Saat offline: banner "Anda sedang offline" tampil dan tombol kirim dinonaktifkan; draft tetap aman.
- Saat kembali online: repository menarik data terbaru dari Supabase dan memperbarui cache.
- **Antrean upload offline TIDAK dikerjakan** (di luar ruang lingkup).

**Skema SQLite** (`database_helper.dart` membuat tabel; DAO ada di `draft_dao.dart` dan `history_cache_dao.dart`):

| Tabel | Kolom | Catatan |
|---|---|---|
| `draft_order` | `user_id` TEXT **UNIQUE**, `service_id`, `alamat`, `kecamatan`, `lat` REAL, `lng` REAL, `jadwal` TEXT (ISO 8601), `catatan`, `faktor_satuan` REAL, `addon_ids` TEXT (JSON array), `foto_lokasi_path` TEXT, `updated_at` TEXT | Satu draft aktif per pengguna. Foto disimpan di folder dokumen aplikasi (`path_provider`). Dihapus setelah order terkirim atau draft dibuang |
| `riwayat_cache` | `order_id` TEXT **PK**, `user_id`, `kode_order`, `layanan_nama`, `status`, `jadwal`, `harga_final` REAL, `created_at`, `payload_json` TEXT, `cached_at` TEXT | Ditimpa tiap sinkronisasi; hanya order milik `user_id` yang sedang login |

---

## 11. Fitur Perangkat

| Fitur | Plugin | Penggunaan |
|---|---|---|
| Kamera | `image_picker` | Foto lokasi, bukti sebelum/sesudah, KTP/foto diri mitra, bukti transfer, foto profil |
| GPS | `geolocator` | Pin alamat order, jarak ke titik pusat (cek radius), lokasi mitra saat ambil order (hitung biaya jarak) dan snapshot saat `menuju_lokasi` |
| Peta | `flutter_map` + `latlong2` | Titik order & snapshot mitra (tanpa API key) |
| Notifikasi lokal | `flutter_local_notifications` | **3 event:** order masuk (mitra), status order berubah (pelanggan), permintaan persetujuan biaya (pelanggan) |
| Penyimpanan lokal | `sqflite` | Draft order, cache riwayat |
| Konektivitas | `connectivity_plus` | Banner offline, nonaktifkan tombol kirim |

> Keterbatasan: notifikasi berbasis polling, **hanya muncul saat app berjalan** (tanpa FCM). Dicatat jujur di laporan.

---

## 12. Keamanan Data

- **Tidak ada API key / password di repo.**
  - Supabase URL & Anon Key dibaca melalui `String.fromEnvironment` di `core/config/env.dart`; berikan nilainya dari `dart_defines.json` menggunakan `--dart-define-from-file=dart_defines.json`.
- `.gitignore` wajib memuat: `.env`, `*.keystore`, `key.properties`, `google-services.json` (jika ada), `build/`, `.dart_tool/`.
- Semua tabel Supabase **wajib RLS aktif** sejak awal. `service_role` key **tidak boleh** ada di aplikasi.
- Storage private + signed URL untuk dokumen & foto sensitif.
- Alamat lengkap, no HP, dan foto lokasi pelanggan hanya terbuka untuk mitra **setelah** `diambil_mitra`.
- Log AI (`docs/ai-log/`) **dilarang memuat** URL/key/token/password.

---

## 13. Navigasi & Routing

- Gunakan **named routes** di `core/routing/app_router.dart`.
- **Role guard**: setelah login, router memeriksa `profiles.role` dan mengarahkan ke:
  - `pelanggan` → Home Pelanggan (Screen 6)
  - `mitra` → Dashboard Mitra (Screen 14); bila `is_verified = false` atau `is_suspended = true`, Screen 14 hanya menampilkan layar status (tanpa daftar order, toggle online nonaktif). Status dokumen `rejected` ditampilkan sebagai "Ditolak" beserta `catatan_admin` dan tombol kirim ulang dokumen
  - `admin` → Admin Verifikasi Mitra (Screen 19)
- Jika `profiles.role` tidak dikenal atau token invalid → kembali ke Login (Screen 2).

---

## 14. Pembagian Tugas & Jadwal

Tidak dimuat di dokumen ini. Lihat:
- `docs/TASKS.md` — PIC per screen, task ber-ID, status.
- `docs/RENCANA_KERJA.md` — jadwal per hari, checkpoint merge, jalur minimum.

---

## 15. Definition of Done (DoD) Tiap Screen

Sebuah screen dianggap selesai jika:
1. Berfungsi di HP fisik (APK debug).
2. Validasi form aktif.
3. Menangani **loading, empty, error + retry**.
4. Data berasal dari Supabase atau SQLite (bukan hardcode).
5. Tidak ada secret di kode.
6. Sudah diuji kasus negatif minimal 1 (mis. input kosong, offline, dobel ambil order).
7. Tercatat di `docs/TASKS.md` (status DONE) dan `docs/ai-log/<NIM>.md`.
8. Tampilan lolos pengecekan DESIGN_SYSTEM §13: tanpa overflow pada font scale sistem 1.3, touch target ≥ 48 dp, dan halaman data dinamis punya pull-to-refresh atau tombol refresh.

---

## 16. Out of Scope (Tidak Dikerjakan)

Sama dengan `PRD.md` §4.2:
- Payment gateway (Midtrans/Xendit/dll.) dan e-wallet terintegrasi
- Live GPS tracking streaming & background location service
- Chat real-time pelanggan–mitra
- Push notification (FCM)
- Reschedule order, bundling layanan, mitra favorit
- Skor penalti otomatis
- Antrean upload offline, logo watermark
- Dark mode, multi-bahasa, versi iOS
- Panel web Admin terpisah (Admin tetap di aplikasi mobile)

---

## 17. Referensi Terkait

- `docs/PRD.md` — kebutuhan produk & user story
- `docs/TASKS.md` — pembagian tugas & breakdown task
- `docs/RENCANA_KERJA.md` — jadwal & checkpoint
- `AGENTS.md` — aturan kerja agen AI + aturan AI-log
- `docs/ai-log/<NIM>.md` — jejak prompt & verifikasi mahasiswa
- `docs/FORM_RANCANGAN.md` — salinan Form 1–6 worksheet
- `docs/DESIGN_SYSTEM.md` — panduan UI/UX, komponen reusable, watermark
- `docs/input/ide.md` — ide awal kelompok (bukti proses)

> Setiap keputusan teknis baru di tengah proyek → update file ini dan commit.
> Jangan pernah menaruh Supabase URL/Key asli di file ini.

---

## 18. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.0–1.2 | 17 Des 2026 | Versi awal dan sinkronisasi dengan PRD v1.2 | Tim |
| 1.3 | 17 Des 2026 | Biaya jarak dari lokasi mitra (kolom `jarak_pusat_km`, `jarak_mitra_km`, `biaya_diajukan_at`; setting baru); kontrak RPC (§5.14); spesifikasi Form Order (§3.1); skema SQLite (§10); daftar widget, theme, dan 4 model baru; state mitra ditolak + kirim ulang; trigger `handle_new_user`; komplain sejak `diambil_mitra`; jadwal min. 2 jam; reset pembatalan mitra; timeout biaya tambahan; syarat foto; policy storage; DoD butir 8 | Tim |
