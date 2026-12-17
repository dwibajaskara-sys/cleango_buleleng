# Ide Awal & Kesepakatan Kelompok

> **Status dokumen:** Draft ide awal (bukan dokumen final).  
> **Fungsi:** Bukti proses kolaborasi kelompok sebelum penyusunan `docs/PRD.md`.  
> **Terakhir diperbarui:** 2026-12-17  
> **Catatan sinkronisasi:** keputusan final ada di `docs/PRD.md` v1.3. Bila berbeda dengan dokumen ini, **PRD yang berlaku**. Isi brainstorming sengaja dipertahankan sebagai bukti proses.

---

## 1. Identitas Kelompok

| Komponen | Detail |
|---|---|
| Kelompok / Kelas | Kelompok CleanGo — Kelas 5A |
| Ketua Kelompok | **I Kadek Dwi Bajaskara** (2415051068, @dwibajaskara-sys) |
| Anggota 1 | **Syaeful Darmawan** (2415051059, @Syaeful02) |
| Anggota 2 | **Ketut Rona Dino** (2415051108, @ketutronadino-wq) |
| Repository GitHub | https://github.com/dwibajaskara-sys/cleango_buleleng |
| Dosen Pengampu | Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. |
| Teaching Assistant | Made Yuda Sadewa, S.Pd. |

---

## 2. Nama Aplikasi

**CleanGo Buleleng — Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi**

---

## 3. Masalah Nyata

Mahasiswa kost, pekerja, dan rumah tangga di Buleleng kesulitan mendapatkan jasa cleaning service yang terpercaya, cepat, dan transparan. Proses pemesanan masih via telepon/WhatsApp sehingga:

- Jadwal tidak pasti
- Harga tidak transparan
- Petugas tidak terverifikasi
- Tidak ada bukti pekerjaan (foto sebelum/sesudah)

Di sisi lain, mitra cleaner lokal sulit mendapatkan order karena belum punya saluran promosi digital dan manajemen pesanan yang rapi.

---

## 4. Pengguna Sasaran & Peran

| Peran | Deskripsi | Kebutuhan Utama |
|---|---|---|
| **Pelanggan** | Mahasiswa kost, pekerja, ibu rumah tangga | Membuat pesanan, memantau status, membayar, memberi rating |
| **Mitra Cleaner** | Petugas kebersihan terverifikasi | Mengatur status online, mengambil order, mengerjakan, mengunggah bukti sebelum/sesudah, melihat pendapatan & rating |
| **Admin** | Pengelola platform | Verifikasi mitra, kelola layanan & tarif, pantau transaksi, tangani komplain/sengketa |

---

## 5. Batasan Awal (Kesepakatan Tim)

| Aspek | Keputusan |
|---|---|
| Payment gateway | ❌ Tidak digunakan. Pembayaran **COD** atau **transfer manual** + upload bukti |
| Tracking | ✅ Cukup **status timeline + GPS snapshot**, bukan live streaming GPS |
| Foto bukti | ✅ Wajib **sebelum & sesudah** dengan kamera + watermark/timestamp |
| Backend | ✅ **Supabase** (Auth, Postgres, Storage, RLS) |
| Database lokal | ✅ **SQLite** untuk draft order + cache riwayat (antrean upload offline **dibatalkan**, lihat PRD) |
| Notifikasi | ✅ `flutter_local_notifications` + **polling** Supabase (hanya saat app berjalan) |
| Peta | ✅ `flutter_map` (OSM) atau koordinat + tombol buka Google Maps |
| Verifikasi mitra | ✅ Wajib upload KTP/KTM + foto diri + keahlian, menunggu approve Admin |
| Double order | ✅ Dicegah dengan penguncian order atomik (status `menunggu_mitra` → `diambil_mitra`) |
| Wilayah | ✅ Buleleng, radius maks. 10 km dari titik pusat Kampus Undiksha Singaraja |
| Rekening mitra | ✅ Wajib diisi saat registrasi mitra (transfer langsung ke mitra, tanpa komisi) |
| Kedaluwarsa order | ✅ 30 menit tanpa mitra (atau 1 jam sebelum jadwal) → status `kedaluwarsa` |

---

## 6. Ide Fitur Awal (Brainstorming)

### Pelanggan
- [ ] Register/Login
- [ ] Lihat daftar layanan + tarif
- [ ] Form order: layanan, alamat + pin GPS, jadwal, catatan, upload foto lokasi
- [ ] Estimasi harga transparan (tarif + jarak + tambahan)
- [ ] Konfirmasi pesanan & batalkan selama belum diambil mitra
- [ ] Tracking status order (timeline)
- [ ] Pembayaran COD / transfer manual + upload bukti
- [ ] Rating & ulasan (sekali setelah selesai)
- [ ] Riwayat order + filter status

### Mitra Cleaner
- [ ] Register + upload KTP/KTM, foto diri, keahlian
- [ ] Toggle status Online/Offline
- [ ] Daftar order masuk (`menunggu_mitra`)
- [ ] Ambil order (atomik, anti double-order)
- [ ] Update status: `diambil_mitra` → `menuju_lokasi` → `dikerjakan`
- [ ] Upload foto bukti sebelum & sesudah
- [ ] Ajukan biaya tambahan (perlu persetujuan pelanggan)
- [ ] Tandai selesai → `menunggu_pembayaran`
- [ ] Konfirmasi pembayaran COD / verifikasi bukti transfer
- [ ] Lihat pendapatan & rating

### Admin
- [ ] Verifikasi mitra (approve/reject)
- [ ] CRUD layanan & tarif
- [ ] Monitoring transaksi
- [ ] Tangani komplain/sengketa

---

## 7. Alur Status Order (State Machine)

### 7.1 Urutan Status Utama
```text
draft (hanya SQLite)
→ menunggu_mitra
→ diambil_mitra
→ menuju_lokasi
→ dikerjakan
→ menunggu_pembayaran
→ selesai
```

### 7.2 Penjelasan Tiap Status

| Status | Arti | Siapa yang Mengubah | Yang Terjadi di Aplikasi |
|---|---|---|---|
| `draft` | Pesanan masih diisi pelanggan, belum dikirim | Pelanggan (otomatis) | Form order tersimpan di SQLite lokal; belum masuk database Supabase. Bisa dibatalkan/ditinggal tanpa efek. |
| `menunggu_mitra` | Pesanan sudah dikirim, menunggu ada mitra yang mengambil | Pelanggan (saat klik "Buat Pesanan") | Order muncul di daftar order masuk mitra yang online. Pelanggan bisa membatalkan selama status ini. |
| `diambil_mitra` | Ada mitra yang mengambil order | Mitra (klik "Ambil Order") | Order terkunci untuk mitra tersebut (anti double-order). Mitra lain tidak bisa mengambil. |
| `menuju_lokasi` | Mitra sedang dalam perjalanan ke lokasi pelanggan | Mitra (klik "Mulai Jalan") | GPS snapshot mitra disimpan; pelanggan melihat status "Mitra sedang menuju lokasi". |
| `dikerjakan` | Mitra sudah tiba dan sedang membersihkan | Mitra (klik "Mulai Kerja") | Mitra upload foto bukti **sebelum**; pelanggan melihat status "Sedang dikerjakan". |
| `menunggu_pembayaran` | Pekerjaan selesai, mitra upload foto **sesudah**, tinggal bayar | Mitra (klik "Selesai") | Pelanggan memilih COD atau transfer manual + upload bukti. |
| `selesai` | Pembayaran terkonfirmasi | Mitra/Admin (konfirmasi bayar) | Pelanggan bisa memberi rating; order masuk riwayat. |

### 7.3 Status Cabang (Alternatif)

| Status Cabang | Kapan Terjadi |
|---|---|
| `dibatalkan_pelanggan` | Pelanggan batal saat status masih `draft` atau `menunggu_mitra` |
| `dibatalkan_mitra` | Mitra batal pada `diambil_mitra` atau `menuju_lokasi` (alasan wajib) → order **kembali** ke `menunggu_mitra` + catat penalti. Ini aksi, **bukan status tersimpan**; setelah `dikerjakan` tidak bisa batal |
| `kedaluwarsa` | Tidak ada mitra yang mengambil sampai batas waktu (30 menit, atau 1 jam sebelum jadwal) |
| `dispute/komplain` | Ada sengketa (mis. pelanggan klaim tidak bersih) → ditangani Admin |

### 7.4 Visual Alur

```text
[Pelanggan isi form]
        │
        ▼
     draft (SQLite) ───────────────► dibatalkan / ditinggal
        │  (klik "Buat Pesanan")
        ▼
  menunggu_mitra ──────────────────► dibatalkan_pelanggan
        │            └──────────────► kedaluwarsa
        │  (mitra klik "Ambil")
        ▼
  diambil_mitra ───────────────────► [mitra batal] ──► kembali ke menunggu_mitra
        │  (mitra klik "Mulai Jalan")
        ▼
  menuju_lokasi ───────────────────► [mitra batal] ──► kembali ke menunggu_mitra
        │  (mitra klik "Mulai Kerja")
        ▼
   dikerjakan
        │  (foto sesudah + klik "Selesai")
        ▼
 menunggu_pembayaran
        │  (pembayaran dikonfirmasi)
        ▼
     selesai ──► [Pelanggan beri rating]
        │
        └──► dispute/komplain (jika ada masalah)
```

### 7.5 Aturan Penting

1. Order hanya bisa diambil jika `status = menunggu_mitra` dan mitra `is_online = true` + `is_verified = true` + `is_suspended = false`.
2. Jika mitra membatalkan setelah mengambil, order kembali ke `menunggu_mitra` dan tercatat di riwayat/penalti.
3. Harga final default = estimasi. Perubahan harga wajib persetujuan pelanggan.
4. Rating hanya bisa diberikan sekali setelah status `selesai`.
5. Pelanggan hanya bisa batal saat `draft` / `menunggu_mitra`; setelah diambil mitra, gunakan komplain.
6. Mitra boleh batal hanya pada `diambil_mitra` / `menuju_lokasi`, dengan alasan wajib.

### 7.6 Kenapa Alur Ini Penting?

- **Mencegah double-order**: hanya order berstatus `menunggu_mitra` yang bisa diambil. Saat mitra klik "Ambil", status langsung berubah jadi `diambil_mitra` (atomic update di Supabase), jadi mitra lain tidak bisa mengambil order yang sama.
- **Transparansi**: pelanggan selalu tahu posisi pesanannya (mirip tracking Gojek).
- **Validasi aksi**: tombol di aplikasi muncul sesuai status.
  - Tombol "Batalkan" hanya muncul saat `draft` / `menunggu_mitra`.
  - Tombol "Ambil Order" hanya muncul untuk mitra saat `menunggu_mitra`.
  - Tombol "Beri Rating" hanya muncul saat `selesai`.
- **Audit & penalti**: kalau mitra batal, tercatat di riwayat sehingga bisa diberi penalti.

### 7.7 Contoh Implementasi (Dart/Flutter)

```dart
enum OrderStatus {
  draft, // hanya di SQLite (client), tidak masuk tabel orders
  menungguMitra,
  diambilMitra,
  menujuLokasi,
  dikerjakan,
  menungguPembayaran,
  selesai,
  dibatalkanPelanggan,
  kedaluwarsa,
  dispute,
}

// Contoh validasi aksi (validasi sebenarnya juga dijaga di database)
bool bisaDiambilMitra(OrderStatus s) => s == OrderStatus.menungguMitra;
bool bisaDibatalkanPelanggan(OrderStatus s) =>
    s == OrderStatus.draft || s == OrderStatus.menungguMitra;
bool bisaDibatalkanMitra(OrderStatus s) =>
    s == OrderStatus.diambilMitra || s == OrderStatus.menujuLokasi;
bool bisaDiberiRating(OrderStatus s) => s == OrderStatus.selesai;
```