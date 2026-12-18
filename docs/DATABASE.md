# DATABASE.md — Kontrak Database CleanGo Buleleng

| | |
|---|---|
| Versi | 1.0 |
| Tanggal | 18 Desember 2026 |
| PIC | Kara (Ketua) |
| Sumber kebenaran | `supabase/migrations/*.sql` + `supabase/seed.sql` (sesuai `ARCHITECTURE.md` v1.3 §5–§9) |

> Dokumen ini ringkasan untuk **semua anggota dan agen AI**. Baca sebelum menulis Repository.
> Bila kode Anda tidak cocok dengan database, **sesuaikan kode Anda dulu**. Jika benar-benar perlu
> perubahan database, **jangan ubah sendiri**: laporkan ke Kara (lihat §11).

---

## 1. Aturan Emas

1. Klien **tidak pernah** `INSERT/UPDATE/DELETE` langsung ke `orders`, `order_addons`, `order_status_history`, `mitra_cancel_log`, `complaints`, `app_settings`. Semua lewat **RPC** (§5).
2. Mitra **tidak bisa** membaca tabel `orders` sebelum mengambil order. Daftar order masuk = view `orders_public`.
3. Kolom `*_url` berisi **path objek storage** (mis. `uid/ktp.jpg`), **bukan URL**. Tampilkan dengan signed URL (`createSignedUrl`).
4. Uang bertipe `numeric(12,0)`. Di Dart baca `(json['x'] as num)`, jangan `as int`/`as double`.
5. Pesan error dari RPC/trigger sudah **berbahasa Indonesia** dan layak tampil ke pengguna: ambil `PostgrestException.message`.
6. Waktu dari server dalam UTC (`timestamptz`). Tampilkan dalam WITA (UTC+8) memakai `intl`.
7. Anon (belum login) **tidak punya akses apa pun** ke tabel/RPC, kecuali `auth.signUp/signIn/resetPassword`.

---

## 2. Peran & Akun

| Peran | Cara terbentuk |
|---|---|
| `pelanggan` | Daftar dari aplikasi (Screen 3) |
| `mitra` | Daftar dari aplikasi (Screen 4); wajib disetujui Admin (`is_verified`) |
| `admin` | Dibuat manual oleh Kara; **tidak bisa** dibuat dari aplikasi |

**Register (baris `profiles` dibuat otomatis oleh trigger).** Kirim data lewat `data` pada `signUp`:

```dart
// Pelanggan
await supabase.auth.signUp(email: e, password: p,
  data: {'role': 'pelanggan', 'nama': nama, 'no_hp': noHp});

// Mitra
await supabase.auth.signUp(email: e, password: p, data: {
  'role': 'mitra', 'nama': nama, 'no_hp': noHp, 'area_layanan': kecamatan,
  'rekening_bank': bank, 'rekening_no': noRek, 'rekening_nama': atasNama});
```

Role selain `mitra` otomatis menjadi `pelanggan`. Setelah `signUp`, sesi langsung aktif (konfirmasi email dimatikan), jadi upload dokumen bisa dilakukan segera.

**Role guard:** baca `profiles` milik sendiri (`id = auth.uid()`). Kolom `role`, `is_verified`, `is_suspended`, `rating_rata` **tidak bisa diubah** dari klien (perubahan diabaikan diam-diam).

---

## 3. Tabel

| Tabel | Kolom penting | Baca | Tulis langsung |
|---|---|---|---|
| `profiles` | id, role, nama, no_hp, email, alamat_default, foto_profil_url, is_verified, is_online, is_suspended, area_layanan, rekening_bank/no/nama, rating_rata | sendiri; Admin semua | update sendiri (nama, no_hp, alamat_default, foto_profil_url, is_online, rekening_*, area_layanan); Admin update `is_verified`/`is_suspended` |
| `mitra_documents` | mitra_id, foto_ktp_url, foto_diri_url, keahlian, status (`menunggu/approved/rejected`), catatan_admin | mitra: sendiri; Admin semua | mitra: **insert** (status `menunggu`; ditolak bila masih ada baris `menunggu`/`approved`); Admin: **update** status + catatan_admin (alasan wajib bila `rejected`) |
| `services` | nama, deskripsi, tarif_dasar, satuan (`per_order/per_m2/per_jam`), aktif | yang `aktif` (+ layanan di order sendiri); Admin semua | Admin CRUD |
| `service_addons` | nama, harga, aktif | yang `aktif`; Admin semua | Admin CRUD |
| `app_settings` | key, value (teks), keterangan | semua login | tidak ada (ubah via SQL Editor) |
| `orders` | lihat §3.1 | pelanggan: miliknya; mitra: yang `mitra_id` = dirinya; Admin semua | **tidak ada** (RPC) |
| `order_addons` | order_id, addon_id, nama, harga | ikut hak baca order | tidak ada (RPC `buat_order`) |
| `order_status_history` | order_id, status, oleh, catatan, created_at | ikut hak baca order | tidak ada (trigger) |
| `payments` | order_id, metode (`cod/transfer`), nominal, bukti_url, status (`menunggu_verifikasi/lunas/ditolak`), alasan_tolak, verified_by | ikut hak baca order | pelanggan **insert**; konfirmasi lewat RPC |
| `ratings` | order_id (unik), pelanggan_id, mitra_id, bintang 1–5, ulasan | pelanggan/mitra terkait; Admin | pelanggan **insert** sekali |
| `complaints` | order_id, pelapor_id, isi, status (`open/diproses/selesai`), tindakan_admin, tanggapan_admin | pelapor; mitra order tsb; Admin | tidak ada (RPC) |
| `mitra_cancel_log` | order_id, mitra_id, alasan | mitra sendiri; Admin | tidak ada (RPC) |

### 3.1 Kolom `orders`
`id, kode_order (CG-2026-0001), pelanggan_id, mitra_id, service_id, alamat, kecamatan, lat, lng, jarak_pusat_km, jarak_mitra_km, foto_lokasi_url, jadwal, catatan, faktor_satuan, estimasi_harga, biaya_jarak, harga_final, biaya_tambahan, alasan_biaya, biaya_diajukan_at, persetujuan_biaya (tidak_ada|menunggu|disetujui|ditolak), status, kedaluwarsa_at, mitra_lat, mitra_lng, mitra_snapshot_at, foto_sebelum_url, foto_sesudah_url, created_at, updated_at`

### 3.2 `app_settings` (nilai bertipe teks, ubah ke angka di klien)
`titik_pusat_lat`, `titik_pusat_lng`, `radius_max_km`=10, `gratis_km`=3, `tarif_per_km`=2000, `biaya_jarak_maks`=20000, `batas_biaya_tambahan_persen`=50, `kedaluwarsa_menit`=30, `jadwal_min_jam`=2, `jadwal_maks_hari`=7, `persetujuan_biaya_menit`=30, `komplain_maks_hari`=3.
Baca dari tabel, **jangan hardcode** (mis. di `price_calculator` untuk `biaya_jarak_maks`).

### 3.3 Draft Order Pelanggan (SQLite lokal)

Draft disimpan lokal di tabel `draft_order`; tabel ini **bukan** bagian dari Supabase
dan tidak memerlukan perubahan skema atau RLS Supabase.

| Kolom | Tipe | Catatan |
|---|---|---|
| `user_id` | TEXT, UNIQUE, NOT NULL | Satu draft per pengguna |
| `service_id`, `alamat`, `kecamatan` | TEXT | Kecamatan wajib diisi di Form Order dan dikirim terpisah sebagai `p_kecamatan` ke RPC `buat_order` |
| `lat`, `lng`, `faktor_satuan` | REAL | Pin lokasi dan luas/durasi |
| `jadwal` | TEXT | ISO 8601 UTC |
| `catatan`, `foto_lokasi_path` | TEXT | Path foto lokal berada di folder dokumen aplikasi |
| `addon_ids` | TEXT | JSON array ID add-on |
| `updated_at` | TEXT | ISO 8601 UTC |

Database lokal versi 2 menambahkan kolom nullable `kecamatan` melalui
`ALTER TABLE draft_order ADD COLUMN kecamatan TEXT`. Draft lama tetap terbaca;
pengguna perlu mengisi Kecamatan sebelum melanjutkan order.

---

## 4. View (read-only)

| View | Isi | Untuk |
|---|---|---|
| `orders_public` | `id, kode_order, service_id, kecamatan, jarak_pusat_km, jadwal, estimasi_harga, status, kedaluwarsa_at` — hanya `menunggu_mitra` yang belum kedaluwarsa. **Kosong** bila pemanggil bukan mitra verified+online+tidak suspended | Dashboard Mitra (Screen 14) |
| `mitra_public` | `id, nama, foto_profil_url, rating_rata, area_layanan, no_hp, rekening_bank, rekening_no, rekening_nama`. Baris hanya untuk diri sendiri, Admin, atau mitra yang memegang order milik pemanggil | Timeline (10), Pembayaran (11) |
| `pelanggan_kontak` | `order_id, pelanggan_id, nama, no_hp` untuk order aktif milik mitra pemanggil (`diambil_mitra`…`menunggu_pembayaran`) | Detail Order Mitra (15) |

`orders_public` tidak punya relasi ke `services`; ambil nama layanan dari tabel `services` berdasarkan `service_id`.

---

## 5. RPC (`supabase.rpc('nama', params: {...})`)

Nama parameter **harus persis** (awalan `p_`). Semua hanya untuk pengguna login.

| RPC | Pemanggil | Parameter | Hasil |
|---|---|---|---|
| `server_time` | semua | — | timestamp server (untuk watermark) |
| `expire_stale_orders` | semua | — | void. **Panggil di setiap siklus polling** (Dashboard Mitra, Timeline) |
| `buat_order` | pelanggan | `p_service_id, p_alamat, p_kecamatan, p_lat, p_lng, p_foto_lokasi_url, p_jadwal, p_catatan, p_faktor_satuan, p_addon_ids` (uuid[]) | 1 baris `orders` |
| `batalkan_order_pelanggan` | pelanggan | `p_order_id` | `orders` |
| `ambil_order` | mitra | `p_order_id, p_lat, p_lng` | **list**: berisi 1 order bila sukses, **kosong** bila sudah diambil mitra lain → tampilkan "Order sudah diambil mitra lain" |
| `simpan_foto_kerja` | mitra pemilik | `p_order_id, p_jenis` (`'sebelum'`/`'sesudah'`), `p_path` | `orders` |
| `ubah_status_order` | mitra pemilik | `p_order_id, p_status_baru, p_lat?, p_lng?, p_catatan?` | `orders` |
| `batalkan_order_mitra` | mitra pemilik | `p_order_id, p_alasan` | `orders` (kembali `menunggu_mitra`) |
| `ajukan_biaya_tambahan` | mitra pemilik | `p_order_id, p_nominal, p_alasan` | `orders` |
| `putuskan_biaya_tambahan` | pelanggan | `p_order_id, p_setuju` (bool) | `orders` |
| `konfirmasi_pembayaran` | mitra pemilik / Admin | `p_payment_id, p_terima` (bool), `p_alasan_tolak?` | `payments` |
| `ajukan_komplain` | pelanggan | `p_order_id, p_isi` | `complaints` |
| `tanggapi_komplain` | Admin | `p_complaint_id, p_tindakan, p_tanggapan` | `complaints` |

`p_tindakan`: `ditolak`, `peringatan_mitra`, `suspend_mitra`, `koreksi_harga`, `dispute`.
RPC yang mengembalikan satu baris memberi objek JSON (`Map`); `ambil_order` memberi `List`.

**Urutan wajib sisi mitra:** `ambil_order` → `ubah_status_order('menuju_lokasi', lat, lng)` → ambil foto sebelum, upload, `simpan_foto_kerja('sebelum')` → `ubah_status_order('dikerjakan')` → foto sesudah, upload, `simpan_foto_kerja('sesudah')` → `ubah_status_order('menunggu_pembayaran')`.
Foto sebelum disimpan saat status `menuju_lokasi` atau `dikerjakan`; foto sesudah saat `dikerjakan`.

---

## 6. Status Order

```
menunggu_mitra → diambil_mitra → menuju_lokasi → dikerjakan → menunggu_pembayaran → selesai
cabang: dibatalkan_pelanggan | kedaluwarsa | dispute
mitra batal (diambil_mitra / menuju_lokasi) → kembali menunggu_mitra (biaya jarak & data mitra & foto di-reset)
```

| Aksi | Boleh bila status | Lewat |
|---|---|---|
| Pelanggan batal | `menunggu_mitra` | `batalkan_order_pelanggan` |
| Mitra ambil | `menunggu_mitra`, belum kedaluwarsa | `ambil_order` |
| Mitra batal | `diambil_mitra`, `menuju_lokasi` | `batalkan_order_mitra` |
| Biaya tambahan diajukan | `dikerjakan`, sekali per order, maks. 50% estimasi | `ajukan_biaya_tambahan` |
| Bayar (insert `payments`) | `menunggu_pembayaran` | insert langsung |
| Rating (insert `ratings`) | `selesai` | insert langsung |
| Komplain | `diambil_mitra`…`menunggu_pembayaran`, atau `selesai` ≤ 3 hari | `ajukan_komplain` |

`draft` hanya ada di SQLite. `dibatalkan_mitra` **bukan** status; cek `order_status_history` / `mitra_cancel_log`.

---

## 7. Harga

```
estimasi_harga = tarif_dasar × faktor_satuan + Σ add-on        (klien Screen 9, dicek ulang server)
biaya_jarak    = min(biaya_jarak_maks, max(0, ceil(jarak_mitra_km) − gratis_km) × tarif_per_km)   (server saat ambil_order)
harga_final    = estimasi_harga + biaya_jarak + biaya_tambahan (bila disetujui)
```
`faktor_satuan`: `per_order` = 1, `per_m2` = luas (1–500), `per_jam` = durasi (1–8). Total maksimal Screen 9 = `estimasi_harga + biaya_jarak_maks`.

---

## 8. Insert Langsung yang Diizinkan

```dart
// Pembayaran (status order harus menunggu_pembayaran). nominal & status ditimpa server.
await supabase.from('payments').insert({
  'order_id': id, 'metode': 'transfer', 'bukti_url': path, 'nominal': order.hargaFinal});
// COD: metode 'cod', bukti_url null. Transfer: bukti_url WAJIB.

// Rating (sekali, order selesai). mitra_id isi mitra order.
await supabase.from('ratings').insert({
  'order_id': id, 'pelanggan_id': uid, 'mitra_id': order.mitraId, 'bintang': 5, 'ulasan': '...'});

// Dokumen mitra
await supabase.from('mitra_documents').insert({
  'mitra_id': uid, 'foto_ktp_url': '$uid/ktp.jpg', 'foto_diri_url': '$uid/diri.jpg', 'keahlian': '...'});
```
Pembayaran ditolak boleh diinsert ulang; hanya satu pembayaran `menunggu_verifikasi`/`lunas` per order.

---

## 9. Storage

| Bucket | Path | Akses |
|---|---|---|
| `mitra-docs` (private) | `<uid>/ktp.jpg`, `<uid>/diri.jpg` | pemilik, Admin |
| `order-photos` (private) | `<uid>/<uuid-bebas>/lokasi.jpg`; mitra: `<uid_mitra>/<order_id>/sebelum.jpg`, `sesudah.jpg` | pengunggah, pelanggan & mitra order tsb, Admin; pengunggah dapat menghapus unggahan miliknya |
| `payment-proofs` (private) | `<uid>/<order_id>/bukti.jpg` | pengunggah, mitra order tsb, Admin |
| `avatars` (public) | `<uid>/avatar.jpg` | baca publik, tulis pemilik |

Aturan: **folder pertama wajib = `auth.uid()` pengunggah**. Maks. 5 MB (avatar 2 MB); hanya jpeg/png/webp. Gunakan `upsert: true` untuk ambil ulang foto. Simpan **path** ke kolom `*_url`. Mitra baru bisa melihat `foto_lokasi_url` setelah mengambil order.

---

## 10. Pola Query per Screen

| Screen | Query |
|---|---|
| Home / Detail (6, 7) | `from('services').select().eq('aktif', true)`, `from('service_addons').select().eq('aktif', true)` |
| Riwayat (13) | `from('orders').select('*, services(nama)').order('created_at', ascending: false)` lalu simpan ke cache SQLite |
| Timeline (10) | `rpc('expire_stale_orders')` → `from('orders').select().eq('id', id)`; riwayat status dari `order_status_history`; mitra dari `mitra_public` (`eq('id', mitraId)`) |
| Pembayaran (11) | `orders` dan pembayaran terbaru dari `payments` (`eq('order_id', id)`); rekening dari `mitra_public`; insert `payments` langsung dan upload bukti transfer ke `payment-proofs` |
| Rating (12) | `orders` dan `ratings` berdasarkan `order_id`; rating baru diinsert langsung setelah order `selesai` |
| Dashboard Mitra (14) | `rpc('expire_stale_orders')` → `from('orders_public').select()`; status verifikasi dari `profiles` + baris terbaru `mitra_documents` |
| Detail Order Mitra (15) | `from('orders').select().eq('id', id)` (hanya setelah diambil), kontak dari `pelanggan_kontak` |
| Pendapatan Mitra (18) | `from('orders').select().eq('mitra_id', uid).eq('status', 'selesai')`, rating dari `ratings` |
| Admin Verifikasi (19) | `mitra_documents` + `profiles` (Admin baca semua); update `mitra_documents.status` + `catatan_admin` (approve otomatis menyalakan `is_verified`); suspend: update `profiles.is_suspended` |
| Admin Monitoring (21) | `orders`, `complaints`, `mitra_cancel_log` (Admin baca semua); tanggapi lewat `tanggapi_komplain` |

---

## 11. Bila Ada yang Tidak Cocok

1. **Periksa kode Anda dulu**: nama parameter RPC, `as num`, path storage, urutan status.
2. Jangan mengubah tabel, policy, atau fungsi lewat Dashboard SQL Editor.
3. Laporkan ke Kara dengan format: `screen/task`, query atau RPC yang dipanggil, **pesan error lengkap**, dan hasil yang diharapkan.
4. Perubahan database selalu berupa **file migrasi baru** di `supabase/migrations/` (jangan edit file lama yang sudah dijalankan), lalu `ARCHITECTURE.md` dan dokumen ini diperbarui.

### Prompt untuk agen AI

> Baca `docs/DATABASE.md`, `docs/ARCHITECTURE.md` §5–§8, dan baris task saya di `docs/TASKS.md`.
> Buat Repository untuk task [Txx] yang cocok dengan kontrak database. Jangan mengubah skema, RLS, atau
> file `supabase/`. Bila database tidak mendukung kebutuhan screen, berhenti dan jelaskan ketidakcocokannya
> (nama tabel/RPC, error, usulan) untuk saya laporkan ke Ketua.

---

## 12. Riwayat Perubahan

| Versi | Tanggal | Perubahan |
|---|---|---|
| 1.0 | 18 Des 2026 | Dokumen awal, sinkron dengan migrasi `20261218080001`–`04` |
