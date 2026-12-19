# TASKS.md — Pembagian Tugas CleanGo Buleleng

| | |
|---|---|
| Versi | 1.1 |
| Terakhir diperbarui | 17 Desember 2026 |
| Acuan | `PRD.md` v1.3, `ARCHITECTURE.md` v1.3, `AGENTS.md` |
| Jadwal | Lihat `docs/RENCANA_KERJA.md` |

> Dokumen ini hanya mengatur **siapa mengerjakan apa**. Kebutuhan produk ada di PRD,
> keputusan teknis ada di ARCHITECTURE, jadwal ada di RENCANA_KERJA.
> Setiap task selesai → ubah kolom **Status** di sini + entri `docs/ai-log/<NIM>.md` + commit.

**Status:** `TODO` → `DOING` → `REVIEW` (PR dibuka) → `DONE` (merge + diuji di HP).
**Prioritas:** `Must` / `Should` / `Could` (MoSCoW dari PRD §5).

---

## 1. Peran & Tanggung Jawab

| Anggota | Peran utama | Tugas non-kode | Screen | Jumlah |
|---|---|---|---|---|
| **I Kadek Dwi Bajaskara (Kara)** — Ketua, 2415051068 | Fondasi + screen universal | Inisialisasi project, membagi tugas, mengatur GitHub & database (Supabase), review/merge PR, build APK & rilis, README, submit E-Learning | 1, 2, 3, 4, 5, 22 | 6 |
| **Syaeful Darmawan** — 2415051059 | Sisi Pelanggan end-to-end | **Laporan Dokumen** untuk pengumpulan (PDF Worksheet + Form 1–6) | 6–13 | 8 |
| **Ketut Rona Dino** — 2415051108 | Sisi Mitra + Admin | **Video demo** 5–6 menit | 14–21 | 8 |

> Setiap anggota mengerjakan **minimal 5 screen**. Kara mengerjakan screen universal (dipakai semua
> peran: splash, login, register, lupa password, profil) sekaligus menyiapkan fondasi yang dipakai
> screen anggota lain. Karena Kara juga memegang project, GitHub, dan database, jumlah screennya paling sedikit.

---

## 2. Pembagian 22 Screen

| No | Screen | PIC | Task | Prioritas | Folder utama |
|---|---|---|---|---|---|
| 1 | Splash + Cek Sesi | Kara | T05 | Must | `features/auth/screen/` |
| 2 | Login | Kara | T06 | Must | `features/auth/screen/` |
| 3 | Register Pelanggan | Kara | T07 | Must | `features/auth/screen/` |
| 4 | Register Mitra + Upload Dokumen | Kara | T08 | Must | `features/auth/screen/` |
| 5 | Lupa Password | Kara | T09 | Should | `features/auth/screen/` |
| 6 | Home Pelanggan | Syaeful | T11 | Must | `features/customer/home/` |
| 7 | Detail Layanan | Syaeful | T12 | Must | `features/customer/home/` |
| 8 | Form Order + Pin GPS + Foto | Syaeful | T13 | Must | `features/customer/order/` |
| 9 | Ringkasan Estimasi Harga | Syaeful | T14 | Must | `features/customer/order/` |
| 10 | Timeline Status Order (+dialog biaya & komplain) | Syaeful | T15 | Must | `features/customer/order/` |
| 11 | Pembayaran COD / Transfer + Bukti | Syaeful | T16 | Must | `features/customer/payment/` |
| 12 | Rating & Ulasan | Syaeful | T17 | Should | `features/customer/rating/` |
| 13 | Riwayat Order Pelanggan | Syaeful | T18 | Must | `features/customer/history/` |
| 14 | Dashboard Mitra (+state verifikasi) | Rona | T21 | Must | `features/mitra/dashboard/` |
| 15 | Detail Order Mitra + Ambil Order | Rona | T22 | Must | `features/mitra/order/` |
| 16 | Halaman Kerja: Foto Sebelum/Sesudah | Rona | T23 | Must | `features/mitra/work/` |
| 17 | Ajukan Biaya Tambahan | Rona | T24 | Should | `features/mitra/work/` |
| 18 | Pendapatan, Rating & Riwayat Mitra | Rona | T25 | Should | `features/mitra/earnings/` |
| 19 | Admin: Verifikasi Mitra | Rona | T26 | Must | `features/admin/verify_mitra/` |
| 20 | Admin: Kelola Layanan & Tarif | Rona | T27 | Must | `features/admin/services/` |
| 21 | Admin: Monitoring & Komplain | Rona | T28 | Should | `features/admin/monitoring/` |
| 22 | Profil & Pengaturan (+S&K) | Kara | T10 | Must | `features/auth/screen/` |

---

## 3. Daftar Task

### 3.1 Fondasi & Infrastruktur (Kara)

| ID | Task | Prioritas | Bergantung pada | Target | Status |
|---|---|---|---|---|---|
| T01 | Inisialisasi project Flutter, dependency, struktur `lib/` sesuai ARCHITECTURE §4, `main.dart` + `app.dart`, izin Android (kamera, lokasi, notifikasi) di `AndroidManifest.xml` | Must | — | CP0 | DONE |
| T02 | GitHub: repo, tambah 2 collaborator, `.gitignore`, proteksi `main`, template PR | Must | — | CP0 | DONE |
| T03a | Supabase tahap 1: project, migrasi skema (ARCH §5), RLS dasar (baca layanan/add-on/`app_settings`, profiles milik sendiri), `seed.sql` (5 layanan + 4 add-on sesuai PRD §7.3; `app_settings` termasuk `biaya_jarak_maks`, `persetujuan_biaya_menit`, `jadwal_min_jam = 2`). **Kara memverifikasi koordinat titik pusat di Google Maps sebelum seed** | Must | T01 | CP1 | DONE |
| T03b | Supabase tahap 2: RLS lengkap (ARCH §6) + policy storage, view `orders_public` & `mitra_public`, seluruh RPC di ARCH §5.14 (`buat_order`, `batalkan_order_pelanggan`, `ambil_order`, `ubah_status_order`, `batalkan_order_mitra`, `ajukan_biaya_tambahan`, `putuskan_biaya_tambahan`, `konfirmasi_pembayaran`, `ajukan_komplain`, `tanggapi_komplain`, `expire_stale_orders`, `server_time`), trigger (validasi transisi, `rating_rata`, `order_status_history`, `handle_new_user`), bucket, akun Admin | Must | T03a | CP2 | DONE |
| T04 | Core bersama, dibagikan lebih dulu sebagai **K1** (RENCANA_KERJA, Kamis 10.30, branch `feat/core-foundation`): `core/theme/*` (4 file), 13 widget reusable DESIGN_SYSTEM §8, seluruh `lib/models/*` (16 file termasuk model draft/cache lokal, ARCH §4), `app_router` (semua nama route + role guard + screen placeholder) dan `app.dart` (`MultiProvider` kosong). Menyusul sebelum CP1: `env`, `supabase_client`, `validators`, `formatters`, `price_calculator` (estimasi + total maksimal, ARCH §8), `database_helper` (skema ARCH §10) | Must | T01 | CP1 | DONE |

### 3.2 Screen Universal (Kara)

| ID | Task | Prioritas | Bergantung pada | Target | Status |
|---|---|---|---|---|---|
| T05 | Screen 1 Splash + cek sesi & role | Must | T04 | CP2 | DONE |
| T06 | Screen 2 Login | Must | T04 | CP2 | DONE |
| T07 | Screen 3 Register Pelanggan | Must | T04 | CP3 | DONE |
| T08 | Screen 4 Register Mitra + upload dokumen + rekening (+ kirim ulang dokumen bila ditolak) | Must | T03a, T04 | CP3 | DONE |
| T09 | Screen 5 Lupa Password | Should | T04 | CP3 | DONE |
| T10 | Screen 22 Profil & Pengaturan + S&K | Must | T04 | CP4 | DONE |

### 3.3 Sisi Pelanggan (Syaeful)

| ID | Task | Prioritas | Bergantung pada | Target | Status |
|---|---|---|---|---|---|
| T11 | Screen 6 Home Pelanggan (+ kartu order aktif → Screen 10) | Must | T03a, T04 | CP2 | DONE |
| T12 | Screen 7 Detail Layanan | Must | T11 | CP2 | DONE |
| T13 | Screen 8 Form Order + GPS + foto + `draft_dao` (SQLite) + validasi sesuai ARCH §3.1 (radius, jadwal ≥ 2 jam, luas/durasi) | Must | T03b (`buat_order`), T04 | CP3 | DONE |
| T14 | Screen 9 Ringkasan Estimasi (harga pokok + add-on, batas maks. biaya jarak, total maksimal) + konfirmasi order | Must | T13 | CP3 | DONE |
| T15 | Screen 10 Timeline + rating mitra + dialog persetujuan biaya + dialog komplain (sejak `diambil_mitra`) + batal | Must | T14, T19 | CP4 | DONE |
| T16 | Screen 11 Pembayaran COD/Transfer + upload bukti | Must | T15 | CP4 | DONE |
| T17 | Screen 12 Rating & Ulasan | Should | T15 | CP4 | DONE |
| T18 | Screen 13 Riwayat + `history_cache_dao` + banner offline | Must | T04 | CP3 | DONE |

### 3.4 Sisi Mitra & Admin (Rona)

| ID | Task | Prioritas | Bergantung pada | Target | Status |
|---|---|---|---|---|---|
| T19 | `core/notif/notification_service.dart`: local notification + polling, 3 event (order masuk, status berubah, persetujuan biaya) | Should | T01 | CP2 | DONE |
| T20 | `core/utils/image_watermark.dart`: watermark teks waktu server (diterima sebagai parameter dari repository, via RPC `server_time`) + kode order, format DESIGN_SYSTEM §10 | Must | T01 | CP2 | DONE |
| T21 | Screen 14 Dashboard Mitra: toggle online, daftar order (`orders_public`), state menunggu verifikasi / ditolak (+alasan) / ditangguhkan | Must | T03b (view), T19 | CP3 | DONE |
| T22 | Screen 15 Detail Order + ambil atomik (kirim GPS mitra) + ubah status + konfirmasi pembayaran + batal mitra | Must | T03b (RPC), T21 | CP3 | DONE |
| T23 | Screen 16 Halaman Kerja: foto sebelum/sesudah + watermark | Must | T20, T22 | CP4 | DONE |
| T24 | Screen 17 Ajukan Biaya Tambahan | Should | T22 | CP4 | DONE |
| T25 | Screen 18 Pendapatan, Rating & Riwayat Mitra | Should | T22 | CP4 | DONE |
| T26 | Screen 19 Admin Verifikasi Mitra (+suspend/aktifkan) | Must | T03b, T08 | CP4 | DONE |
| T27 | Screen 20 Admin Kelola Layanan & Add-on | Must | T03a | CP2 | DONE |
| T28 | Screen 21 Admin Monitoring Transaksi & Komplain | Should | T03b | CP4 | DONE |

### 3.5 Dokumen, Rilis, dan Pengumpulan

| ID | Task | PIC | Prioritas | Target | Status |
|---|---|---|---|---|---|
| T29 | **Laporan Dokumen** pengumpulan: PDF Worksheet + Form 1–6, `docs/FORM_RANCANGAN.md` | Syaeful | Must | Draf CP4, final CP6 | TODO |
| T30 | **Video demo** 5–6 menit: skrip, 3 skenario, pembagian tugas, penjelasan tiap anggota | Rona | Must | Skrip CP4, rekam CP6 | TODO |
| T31 | `README.md` (setup, build, tautan), sinkron dokumen, perbarui status `TASKS.md` | Kara | Must | CP6 | TODO |
| T32 | Build APK pertama (v0.9) dan APK final + GitHub Release `v1.0.0` | Kara | Must | CP4 (v0.9), CP6 (v1.0.0) | TODO |
| T33 | Review PR & merge di setiap checkpoint | Kara | Must | CP1–CP6 | TODO |
| T34 | Uji end-to-end 3 skenario di HP fisik (Pelanggan → Mitra → Admin), catat bug | Semua | Must | CP5 | TODO |
| T35 | Uji anti double-order: 2 akun mitra klik "Ambil" bersamaan | Rona + Kara | Must | CP4–CP5 | TODO |
| T36 | Latihan presentasi tanpa AI: tiap anggota jelaskan alur modulnya dan ubah kecil 3–5 menit | Semua | Must | CP6 | TODO |
| T37 | Submit ke E-Learning Undiksha (PDF laporan, tautan repo, tautan APK, tautan video) | Kara | Must | Sabtu 13.00 | TODO |
| T38 | Kelengkapan `docs/ai-log/<NIM>.md` masing-masing | Semua | Must | CP6 | TODO |

---

## 4. Catatan Task Kompleks

**T03a/T03b — Supabase (Kara).** T03a selesai bila: skema ARCH §5 termasuk kolom baru (`jarak_pusat_km`, `jarak_mitra_km`, `biaya_diajukan_at`), seed 5 layanan + 4 add-on + `app_settings` sesuai PRD §7.3, koordinat titik pusat sudah diverifikasi. T03b selesai bila: semua tabel ber-RLS; `orders_public` tidak membocorkan alamat/lat/lng/no HP/foto lokasi dan hanya terbaca mitra online, terverifikasi, tidak suspended; `ambil_order` mengembalikan kosong bila order sudah diambil, menolak mitra tanpa GPS, dan menghitung `biaya_jarak` (ceil, maks. Rp20.000); transisi ilegal ditolak; `buat_order` menolak jadwal di luar 2 jam–7 hari dan jarak > 10 km serta mengisi `kode_order`; `batalkan_order_mitra` mereset data mitra dan biaya jarak; `handle_new_user` memaksa role `pelanggan`/`mitra`; 1 akun Admin dibuat manual di dashboard.

**T13 — Form Order (Syaeful).** Field dan validasi mengikuti ARCH §3.1. Draft tersimpan ke SQLite setiap perubahan input (skema ARCH §10); tombol kirim nonaktif saat offline; `price_calculator` (milik T04) dipakai, bukan ditulis ulang. Biaya jarak **tidak** dihitung di form (bergantung lokasi mitra); Screen 9 hanya menampilkan batas maksimalnya.

**T22 — Ambil Order (Rona).** Gunakan RPC `ambil_order` dengan GPS mitra; GPS mati → minta aktifkan lokasi. Tampilkan "Order sudah diambil mitra lain" bila hasil kosong. Konfirmasi pembayaran memakai `payment_repository` milik Syaeful lewat provider-nya (bukan repository baru). Ini yang diuji di T35.

**T26 — Verifikasi (Rona).** Alasan wajib saat reject (tampil ke mitra di Screen 14); approve mengubah `is_verified`; suspend/aktifkan mengubah `is_suspended`; dokumen dibuka lewat signed URL; yang dinilai adalah pengajuan dokumen terbaru mitra.

---

## 5. Kepemilikan File Inti

| File / folder | PIC | Aturan |
|---|---|---|
| `pubspec.yaml`, `android/`, `supabase/`, `lib/main.dart`, `lib/app.dart`, `lib/models/`, `lib/core/` (kecuali di bawah) | Kara | Anggota lain minta perubahan lewat Kara. Pengecualian: satu baris route (`app_router.dart`) dan satu Provider (`app.dart`) untuk fitur sendiri, di dalam PR fitur itu |
| `lib/core/notif/`, `lib/core/utils/image_watermark.dart` | Rona | |
| `lib/core/local_db/draft_dao.dart`, `history_cache_dao.dart` | Syaeful | `database_helper.dart` tetap milik Kara |
| `lib/features/auth/` | Kara | |
| `lib/features/customer/`, `payment/`, `history/` | Syaeful | |
| `lib/features/mitra/`, `admin/` | Rona | |
| `README.md`, `docs/` (kecuali di bawah) | Kara | |
| `docs/FORM_RANCANGAN.md`, berkas laporan PDF | Syaeful | |
| `docs/ai-log/<NIM>.md` | Pemilik NIM | |
| `lib/features/customer/payment/customer_payment_repository.dart` | Syaeful | Rona memakainya lewat provider (T22), tidak membuat repository pembayaran sendiri |

---

## 6. Aturan Limpahan Beban

Pembagian di atas tetap. Pada **CP3** dan **CP4**, bila ada anggota yang tertinggal lebih dari 2 task `Must`,
Kara (yang paling sedikit memegang screen) mengambil alih task berikut **sesuai urutan**:

1. dari Rona: T28, lalu T25, lalu T24 (T27 sudah selesai di CP2; T26 tidak dilimpahkan karena Must dan dibutuhkan demo)
2. dari Syaeful: T17, lalu T18

Aturan pelaksanaan:
- Perpindahan ditulis di kolom PIC (`Rona → Kara`) dan di Riwayat Perubahan PRD bila memengaruhi ruang lingkup.
- Selama task itu di tangan Kara, Kara boleh mengubah folder fitur terkait (pengecualian sementara dari §5); ai-log ditulis di file milik pelaksana.
- T25 dan T28 di RENCANA_KERJA berstatus "hanya bila terkejar": jika T23, T26, dan T24 belum selesai pukul 15.00 Jumat, keduanya otomatis dilimpahkan.

---

## 7. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.0 | 17 Des 2026 | Dokumen awal | Tim |
| 1.1 | 17 Des 2026 | T03 dipecah T03a/T03b; target T01, T02, T19, T20 disamakan dengan RENCANA_KERJA; T04 diperluas (theme, 13 widget, 14 model, route, K1); T19/T20 tidak lagi bergantung T04; kepemilikan `android/`, `app.dart`, `payment_repository`; limpahan diperbarui; kriteria T03/T13/T22/T26 disesuaikan dengan biaya jarak dari lokasi mitra | Tim |
