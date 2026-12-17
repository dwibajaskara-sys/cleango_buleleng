# DESIGN_SYSTEM.md — CleanGo Buleleng
**Panduan Visual, Warna, Tipografi, Komponen & Interaksi**

| | |
|---|---|
| Versi | 1.1 |
| Tanggal | 17 Desember 2026 |
| Status | Disepakati seluruh anggota — wajib dipatuhi saat coding |
| Pemilik | Kelompok CleanGo — Kelas 5A |
| Referensi | `docs/PRD.md`, `docs/ARCHITECTURE.md`, `AGENTS.md` |

> **Tujuan dokumen ini:** menjaga konsistensi UI/UX ketika 3 anggota
> mengerjakan modul berbeda secara paralel dengan AI. Semua token warna,
> spacing, radius, tipografi, dan komponen reusable didefinisikan di sini.
>
> **Aturan emas:** Jangan hardcode nilai warna/spacing/radius di widget.
> Selalu gunakan token dari `lib/core/theme/`.

---

## 1. Branding & Identitas

| Aspek | Nilai |
|---|---|
| Nama aplikasi | **CleanGo** |
| Identitas wilayah | **Buleleng** |
| Tagline | *"Bersih Terpercaya, Cepat dan Harga Mempesona."* |
| Konsep logo | **Leaf + Water Drop** (daun = ramah lingkungan, tetesan air = bersih & segar) |
| Sifat desain | Sederhana, natural, minimalis, mudah dikenali |
| Kesan visual | Bersih, rapi, segar, modern, profesional, tidak ramai |

### 1.1 Palet Warna Brand

| Peran | Nama | Nilai (referensi) | Catatan |
|---|---|---|---|
| Primary | **Refreshing Green** | `#0D9488` (teal-green) | Tombol utama, ikon aktif, tautan, aksen |
| Secondary | **Clear Water Blue** | `#0EA5E9` (sky blue) | Aksen pendukung, badge, highlight |
| Background | White | `#FFFFFF` | Latar screen & AppBar |
| Surface | Light Gray | `#F5F7FA` | Latar kartu non-elevated, area sekunder |
| Text Primary | Dark Gray | `#1F2937` | Teks utama |
| Text Secondary | Medium Gray | `#6B7280` | Teks sekunder, caption, tanggal |
| Divider | Light Gray | `#E5E7EB` | Garis bawah AppBar, pemisah list |
| Error | Red | `#DC2626` | Aksi danger, error state |

> Nilai hex di atas adalah **referensi awal**. Semua nilai dikelola di
> `lib/core/theme/app_colors.dart` sebagai `ColorScheme` + token tambahan,
> **bukan hardcode di widget**.

---

## 2. Tema & Mode

- **Mode v1: Light Mode saja.** Dark Mode = **Won't** (tidak dikerjakan v1).
- Semua warna dikelola melalui `ColorScheme` dan theme tokens, bukan hardcode.
- Tujuan: Dark Mode dapat ditambahkan pada pengembangan berikutnya **tanpa refactor besar**.
- Implementasi: `lib/core/theme/app_theme.dart` mendefinisikan `ThemeData` + `ColorScheme.light(...)`.

---

## 3. Warna Semantik Status Order

Menggunakan **gaya tinted badge**: latar warna transparan 10–15%, teks lebih pekat.

| Status | Warna | Keterangan |
|---|---|---|
| `menunggu_mitra` | Amber / Kuning-Oranye | Menunggu mitra |
| `diambil_mitra` | Biru | Diambil mitra |
| `menuju_lokasi` | Biru | Mitra menuju lokasi |
| `dikerjakan` | Biru | Pekerjaan berlangsung |
| `menunggu_pembayaran` | Ungu | Menunggu pembayaran |
| `selesai` | Hijau | Selesai penuh |
| `dibatalkan_pelanggan` | Merah | Dibatalkan pelanggan |
| `kedaluwarsa` | Merah | Lewat batas waktu |
| `dispute` | Merah Tua | Sengketa (ditetapkan Admin dari komplain) |

**Ketentuan tampilan:**
- **Tinted badge**: latar warna transparan 10–15%, teks warna lebih pekat.
- Kontras teks **minimal 4.5:1**.
- **Amber**: gunakan teks **cokelat/oranye tua**, bukan putih.
- Setiap badge **wajib label teks** + disarankan ikon kecil.
- Status aktif biru sama, tetapi dibedakan lewat **teks & ikon** (bukan warna berbeda).
- Implementasi: satu widget reusable **`StatusBadge(status: OrderStatus)`** di `lib/core/widgets/status_badge.dart`.

---

## 4. Warna Aksen Per Peran

**Semua peran menggunakan warna brand yang sama (hijau + biru/teal).**
Tidak ada warna khusus per peran karena:
- Menjaga konsistensi identitas visual.
- Mengurangi jumlah token warna.
- Menghindari benturan dengan warna semantik status order.

Pembeda peran cukup melalui:
- Struktur navigasi (Bottom Nav vs Drawer).
- Label & ikon.
- Badge kecil di halaman profil (`Mitra`, `Admin`).

---

## 5. Tipografi

**Font family (default):** Roboto (default Flutter).
Tidak ada font kustom agar build APK ringan dan tidak perlu meng-commit file font.

| Peran Teks | Ukuran | Bobot | Pemakaian |
|---|---|---|---|
| Headline | 20–22 sp | Bold (700) | Judul halaman utama |
| Title | 16–18 sp | SemiBold (600) | Judul kartu, judul section |
| Body | 14–16 sp | Regular (400) | Isi konten |
| Caption | 12–13 sp | Regular (400) | Tanggal, label kecil, keterangan |
| Button | 14–16 sp | SemiBold (600) | Label tombol |

- **Teks utama**: `#1F2937`.
- **Teks sekunder**: `#6B7280`.
- **Ellipsis** (`overflow: TextOverflow.ellipsis`) untuk teks panjang satu baris (mis. nama layanan di kartu).

---

## 6. Spacing & Radius

**Skala spacing (kelipatan 4):** `4, 8, 12, 16, 24`.

| Elemen | Nilai |
|---|---|
| Padding horizontal screen | **16 px** |
| Padding atas screen | **16 px** |
| Padding bawah screen | **16 px + SafeArea** |
| Padding kartu order | **16 px** |
| Jarak antar komponen | 8–12 px |
| Jarak antar section | 16–24 px |

**Radius:**

| Elemen | Radius |
|---|---|
| Input field, tombol kecil | 8 px |
| Kartu (card) | **12 px** |
| Modal / bottom sheet | 16 px |
| Pill / chip / badge | 20 px |

**Ketentuan implementasi:**
- Wajib `SafeArea` di screen utama.
- Semua nilai spacing & radius dikelola di `lib/core/theme/app_spacing.dart`.
- **Dilarang** menulis `EdgeInsets.all(13)` atau nilai arbitrary di widget tanpa alasan desain.

---

## 7. Navigasi & Layout

### 7.1 Pola Navigasi per Peran

| Peran | Navigasi | Tab / Menu → Screen |
|---|---|---|
| **Pelanggan** | Bottom Navigation (3 tab) | Home (6) · Riwayat (13) · Profil (22) |
| **Mitra** | Bottom Navigation (3 tab) | Dashboard (14) · Pendapatan (18) · Profil (22) |
| **Admin** | Navigation Drawer | Verifikasi (19) · Layanan (20) · Transaksi & Komplain (21) · Profil (22) |

**Catatan:**
- Pelanggan: tombol utama **Pesan Layanan** ada di Detail Layanan (7) → Form Order (8) → Estimasi (9). Order yang sedang berjalan tampil sebagai `OrderCard` di Home dan membuka Timeline (10); Pembayaran (11) dan Rating (12) dibuka dari Timeline.
- Mitra: order masuk dan order aktif ada di Dashboard (14) → Detail Order (15) → Halaman Kerja (16) → Biaya Tambahan (17). Pendapatan (18) berisi tab ringkasan, rating, dan riwayat.
- Admin: Drawer karena menu pengelolaan lebih banyak dan tidak sesering pelanggan/mitra.
- Screen 1–5 (alur auth) tidak memakai navigasi utama.

### 7.2 AppBar

- Latar **putih**, teks & ikon **gelap**.
- **Elevation 0** + garis pemisah bawah **1 px** (`#E5E7EB`).
- Elevation muncul saat di-scroll (opsional).
- Judul di **kiri**, aksi di **kanan**.
- Back button **default bawaan** untuk halaman bertingkat.
- Warna teal/hijau hanya sebagai aksen (ikon aktif, tombol utama, tautan), **bukan latar utama AppBar**.

### 7.3 Padding Screen

- Horizontal **16 px**, atas **16 px**, bawah **16 px + SafeArea**.
- `SafeArea` wajib di screen utama.
- Semua ukuran dari design tokens, jangan hardcode.

---

## 8. Komponen Wajib (Reusable Widgets)

Semua komponen ada di `lib/core/widgets/`.

| Komponen | File | Fungsi |
|---|---|---|
| `StatusBadge` | `status_badge.dart` | Badge status order (tinted) |
| `OrderCard` | `order_card.dart` | Kartu order reusable |
| `AppButton` | `app_button.dart` | Tombol primary/secondary/text/danger + loading state |
| `AppTextField` | `app_text_field.dart` | Input field dengan label, error, ikon |
| `LoadingState` | `loading_state.dart` | Spinner / skeleton |
| `EmptyState` | `empty_state.dart` | Ilustrasi + teks + CTA |
| `ErrorState` | `error_state.dart` | Pesan + tombol Coba Lagi |
| `OfflineBanner` | `offline_banner.dart` | Banner "Anda sedang offline" |
| `AppDialog` | `app_dialog.dart` | Dialog konfirmasi (mis. batal order) |
| `AppBottomSheet` | `app_bottom_sheet.dart` | Bottom sheet (filter, pilih metode bayar) |
| `AppSnackBar` | `app_snackbar.dart` | Feedback sukses/gagal |
| `RefreshButton` | `refresh_button.dart` | Tombol refresh halaman dinamis |
| `RoleBadge` | `role_badge.dart` | Badge kecil `Mitra`/`Admin` di profil |

### 8.1 Hierarki Tombol

| Jenis | Tampilan | Pemakaian |
|---|---|---|
| **Primary** | Filled teal (`#0D9488`), teks putih | Aksi utama per screen (maks. 1 per layar) |
| **Secondary** | Outlined teal | Aksi pendukung |
| **Text Button** | Teks teal tanpa latar | Aksi tersier |
| **Danger** | Filled merah (`#DC2626`), teks putih | Batal / hapus |
| **Loading state** | Spinner kecil di dalam tombol + label tetap | Saat submit |

**Ketentuan:**
- Semua tombol interaktif wajib **ripple/pressed state**.
- Touch target minimal **48×48 dp**.

### 8.2 Form Pattern

- Label **di atas** input, `OutlinedTextField`.
- Error muncul **di bawah input** dengan warna merah + ikon.
- Tombol submit di **bawah form**, lebar penuh (full-width) atau lebar sesuai konteks.
- Keyboard **tidak menutupi** input aktif (gunakan `SingleChildScrollView` + `resizeToAvoidBottomInset`).

### 8.3 Feedback Pattern

- **SnackBar** → sukses / gagal ringan.
- **Dialog** → konfirmasi aksi penting (mis. batal order, konfirmasi pembayaran).
- **BottomSheet** → pilihan (metode bayar, filter, add-on).

### 8.4 Tombol Refresh

- Sediakan **tombol refresh** pada halaman yang menampilkan data dinamis:
  - Daftar pesanan (mitra, admin).
  - Riwayat (pelanggan).
  - Dashboard mitra.
- Bisa berupa **pull-to-refresh** (`RefreshIndicator`) dan/atau ikon refresh di AppBar.

---

## 9. Kartu Order — `OrderCard`

Satu komponen reusable untuk semua halaman (Home/Dashboard Mitra, Riwayat Pelanggan, Monitoring Admin).

**Susunan:**

```
┌────────────────────────────────────────────┐
│ [StatusBadge]            17 Des 2026      │  ← baris atas
│                                            │
│ Bersih Kost                                │  ← tengah (tebal, 1 baris, ellipsis)
│                                            │
│ Rp60.000                  📍 2,4 km        │  ← baris bawah
└────────────────────────────────────────────┘
```

| Parameter | Nilai |
|---|---|
| Radius | **12 px** |
| Padding | **16 px** |
| Latar | Putih di atas Surface (`#F5F7FA`) |
| Ketuk | Seluruh kartu **tappable** → buka detail |
| Efek | Ripple / pressed state |
| `showDistance` | true → tampilkan ikon lokasi + `2,4 km` = jarak lokasi dari titik pusat (`jarak_pusat_km`, untuk mitra/admin); false → sembunyikan (pelanggan) |
| Info tambahan | Admin dapat menampilkan nama pelanggan/mitra (opsional) |

**Implementasi:** satu widget `OrderCard` dengan parameter `showDistance` di `lib/core/widgets/order_card.dart`.

---

## 10. Watermark Foto Bukti

Foto **sebelum** dan **sesudah** wajib memiliki watermark **burned-in** (dibakar ke piksel gambar, bukan overlay UI).

**Ketentuan desain:**
- Posisi: **pojok kanan bawah**.
- Teks: **putih**.
- Latar: **hitam semi-transparan 50–60%**.
- Padding internal: **6–8 px**.
- Sudut: **membulat kecil**.
- Ukuran font: proporsional lebar foto, **±3–4%**.

**Format 2 baris:**

```
17 Des 2026 14:30 WITA
CG-2026-0001
```

**Ketentuan teknis:**
- Watermark dirender ke file gambar **sebelum diunggah** ke Supabase Storage.
- Menggunakan **waktu server** (bukan jam perangkat) untuk menghindari manipulasi waktu; diambil lewat RPC `server_time` dan diteruskan repository ke `image_watermark.dart`.
- Koordinat GPS **sebaiknya** disimpan sebagai metadata pekerjaan.
- Seluruh aplikasi menggunakan zona waktu **WITA (UTC+8)** secara konsisten.

**Implementasi:** `lib/core/utils/image_watermark.dart`.

---

## 11. State Halaman (Wajib di Semua Screen Dinamis)

Setiap screen yang mengambil data dari backend **wajib** menangani 3 kondisi:

| Kondisi | Tampilan |
|---|---|
| **Loading** | Spinner di tengah halaman (atau skeleton shimmer untuk list/kartu) |
| **Empty State** | Ikon / ilustrasi unik + teks penjelasan relevan + CTA bila perlu |
| **Error State** | Pesan kesalahan jelas + tombol **Coba Lagi** |

**Ketentuan:**
- Loading spinner tampil saat pengambilan/pengiriman data.
- Empty state memakai ilustrasi sesuai konteks (bukan hanya teks kosong).
- Error state mudah dipahami + tombol coba lagi.
- **Dilarang** menampilkan halaman kosong saat data gagal dimuat.

**Widget yang dipakai:** `LoadingState`, `EmptyState`, `ErrorState` di `lib/core/widgets/`.

---

## 12. Bahasa, Format & Tone

### 12.1 Bahasa UI

- **Bahasa Indonesia** penuh.
- Istilah teknis tetap boleh dalam bahasa aslinya: **GPS, COD, Timeline, Order**.
- Tidak ada campur aduk label Inggris untuk aksi (mis. gunakan "Simpan", bukan "Save").

### 12.2 Format Angka, Uang, Tanggal, Jam

| Jenis | Format | Contoh |
|---|---|---|
| Uang | `Rp` + titik ribuan, tanpa desimal | `Rp60.000` |
| Tanggal | `d MMM yyyy` (Indonesia) | `17 Des 2026` |
| Jam | 24 jam + WITA | `14:30 WITA` |
| Jarak | koma desimal + `km` | `2,4 km` |
| Kode order | `CG-YYYY-NNNN` | `CG-2026-0001` |

Implementasi formatter: `lib/core/utils/formatters.dart`.

### 12.3 Tone Bahasa

- **Semi-formal & ramah**, tidak kaku, tidak terlalu santai.
- Contoh: *"Silakan pilih layanan"*, *"Pesanan Anda sedang diproses"*, *"Terima kasih, ulasan Anda membantu mitra kami."*
- Hindari emoji berlebihan; boleh emoji tunggal pada judul empty state bila perlu.

### 12.4 Label Tombol Standar

| Label | Dipakai di |
|---|---|
| Pesan Layanan | Detail Layanan (7), memulai order |
| Buat Pesanan | Ringkasan Estimasi (9), mengirim order → `menunggu_mitra` |
| Batalkan Pesanan | Timeline (10), saat `menunggu_mitra` |
| Ambil Order · Mulai Jalan · Mulai Kerja · Selesai | Mitra (15/16) |
| Konfirmasi Pembayaran | Mitra (15) |
| Beri Rating | Timeline (10) setelah `selesai` |
| Ajukan Komplain | Dialog di Timeline (10) / Riwayat (13) |
| Coba Lagi | Semua `ErrorState` |

> Tanggal pada dokumen `.md` boleh ditulis panjang ("17 Desember 2026"); format `17 Des 2026` di atas berlaku untuk UI aplikasi.

---

## 13. Aksesibilitas & Target Perangkat

| Aspek | Ketentuan |
|---|---|
| Target utama | HP **5.5"–6.5"** (Android umum) |
| Uji font scale | Minimal 1× pada **font scale sistem 1.3** — pastikan tidak overflow |
| Touch target | Minimal **48×48 dp** untuk semua elemen interaktif |
| Kontras teks | Minimal **WCAG AA (4.5:1)** |
| Label ikon | Ikon penting punya tooltip / `semanticsLabel` |
| Warna bukan satu-satunya pembeda | Gunakan **ikon + teks** selain warna (mis. StatusBadge) |

---

## 14. Peta Token → File

Semua token wajib di-import dari sini, **bukan hardcode**:

| File | Isi |
|---|---|
| `lib/core/theme/app_colors.dart` | `ColorScheme` + warna semantik status + token netral |
| `lib/core/theme/app_spacing.dart` | Skala spacing 4-8-12-16-24 + radius 8/12/16/20 |
| `lib/core/theme/app_typography.dart` | Text styles (headline, title, body, caption, button) |
| `lib/core/theme/app_theme.dart` | `ThemeData` final (Light Mode v1) |

**Aturan wajib:** semua widget memakai `Theme.of(context)` + token ini. Tidak ada hex/ukuran hardcode di widget mana pun.

---

## 15. Contoh Implementasi Token (Referensi)

```dart
// lib/core/theme/app_colors.dart
class AppColors {
  static const primary   = Color(0xFF0D9488);
  static const secondary = Color(0xFF0EA5E9);
  static const bg        = Color(0xFFFFFFFF);
  static const surface   = Color(0xFFF5F7FA);
  static const textMain  = Color(0xFF1F2937);
  static const textSec   = Color(0xFF6B7280);
  static const divider   = Color(0xFFE5E7EB);
  static const error     = Color(0xFFDC2626);
}

// lib/core/theme/app_spacing.dart
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

class AppRadius {
  static const sm  = 8.0;
  static const md  = 12.0;
  static const lg  = 16.0;
  static const pill = 20.0;
}
```

---

---

## 16. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.0 | 17 Des 2026 | Dokumen awal | Tim |
| 1.1 | 17 Des 2026 | Hapus preamble percakapan; status `dibatalkan_pelanggan` dan `dispute` disamakan dengan enum; navigasi dipetakan ke 22 screen; label "Coba Lagi"; label tombol standar (§12.4); waktu watermark via `server_time` | Tim |
