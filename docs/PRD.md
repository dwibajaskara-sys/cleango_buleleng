# PRD.md — CleanGo Buleleng
**Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi**

| | |
|---|---|
| Versi | 1.3 (Final — siap development 3 hari) |
| Tanggal keputusan | 17 Desember 2026 |
| Status | Disepakati seluruh anggota sebelum coding |
| Pemilik | Kelompok CleanGo — Kelas 5A |
| Anggota | I Kadek Dwi Bajaskara (2415051068, Ketua, @dwibajaskara-sys); Syaeful Darmawan (2415051059, @Syaeful02); Ketut Rona Dino (2415051108, @ketutronadino-wq) |
| Repository | https://github.com/dwibajaskara-sys/cleango_buleleng |
| Deadline eksternal | **Sabtu, 19 Desember 2026** via E-Learning Undiksha |
| Target submit internal | **Sabtu, 19 Desember 2026 pukul 13.00 WITA** (jam kerja berakhir 14.00; 14.00–20.00 hanya cadangan darurat) |
| Jam kerja tim | Kamis & Jumat s.d. 18.00 WITA; Sabtu s.d. 14.00 WITA; Minggu libur |

> Dokumen ini adalah acuan produk. Perubahan ruang lingkup wajib disepakati
> seluruh anggota dan dicatat di bagian "Riwayat Perubahan" di bawah.

---

## 1. Latar Belakang & Permasalahan

Mahasiswa kost, pekerja, dan rumah tangga di Buleleng kesulitan mencari jasa
cleaning service yang terpercaya, cepat, dan transparan. Pemesanan masih
lewat telepon/WhatsApp sehingga jadwal tidak pasti, harga tidak transparan,
petugas tidak terverifikasi, dan tidak ada bukti pekerjaan (foto sebelum/sesudah).
Di sisi lain, mitra cleaner lokal kesulitan mendapat order karena belum punya
saluran promosi digital dan manajemen pesanan yang rapi.

**Urutan masalah yang ingin diselesaikan (prioritas):**
1. **Bukti kerja** — foto sebelum/sesudah sebagai pembeda utama dari WhatsApp.
2. **Kepercayaan mitra** — verifikasi dokumen oleh Admin sebelum boleh ambil order.
3. **Transparansi harga** — estimasi dihitung otomatis di form sebelum konfirmasi.

---

## 2. Tujuan Produk

1. Pelanggan dapat membuat order **< 2 menit**.
2. **100% order selesai** memiliki **foto sebelum dan sesudah** (min. 1 masing-masing).
3. **Tidak ada double-order** ketika 2 mitra mengambil order yang sama secara bersamaan.

**Target capaian UAS (definisi "sukses"):**
- Minimal 15 halaman aktif (target 22) berjalan di APK Android.
- 3 skenario end-to-end lulus di HP fisik.
- Setiap anggota dapat menjelaskan dan mengubah kode modulnya tanpa AI.

---

## 3. Pengguna & Peran

| Peran | Deskripsi | Hak Utama |
|---|---|---|
| **Pelanggan** | Mahasiswa kost, pekerja, ibu rumah tangga di Buleleng | Daftar, buat order, bayar COD/transfer + bukti, rating, komplain, riwayat |
| **Mitra Cleaner** | Petugas kebersihan terverifikasi | Daftar + upload KTP/KTM & foto diri + rekening penerima, atur online/offline, ambil order, upload bukti kerja, ajukan biaya tambahan, lihat pendapatan & rating |
| **Admin** | 1 akun seed via Supabase Dashboard | Verifikasi/suspend mitra, CRUD layanan & tarif, monitoring transaksi, tangani komplain |

**Aturan akun:**
- Satu akun = satu peran (multi-role butuh email berbeda).
- Admin hanya 1 akun seed; tidak ada pendaftaran Admin di aplikasi.
- Mitra mendaftar via Screen 4, wajib verifikasi Admin sebelum boleh ambil order.
- **Rekening/e-wallet penerima transfer = wajib diisi saat registrasi mitra**
  (karena transfer langsung ke mitra, bukan ke Admin).

---

## 4. Ruang Lingkup

### 4.1 In Scope (akan dikerjakan)

- Auth multi-peran: Pelanggan, Mitra (verifikasi), Admin.
- Wilayah operasional: **Buleleng (Singaraja & sekitarnya)**, radius maksimal
  **10 km dari titik pusat tetap** (**Kampus Undiksha**, Jl. Udayana No.11, Singaraja). Order di luar radius
  ditolak di form. Titik pusat hanya untuk batas radius; **biaya jarak dihitung dari lokasi mitra** (§7.3).
- Layanan awal: **5 layanan** (Bersih Kost, Bersih Rumah, Cuci Jendela/Kaca,
  Deep Cleaning, Cuci Sofa & Karpet) — tarif dummy, bisa diubah Admin.
  > **Catatan pengorbanan:** jika waktu mepet (lihat §10.2), turunkan ke **3 layanan**
  > (Bersih Kost, Bersih Rumah, Deep Cleaning) tanpa mengubah struktur data.
- Alur order utuh: pilih layanan → form (alamat, GPS, foto lokasi, jadwal,
  catatan) → estimasi → konfirmasi → menunggu mitra → ambil → menuju lokasi →
  foto sebelum → kerja → foto sesudah → (biaya tambahan bila ada) → bayar →
  rating → riwayat.
- Penjadwalan: min. **2 jam** dari sekarang, maks. **7 hari** ke depan.
- Kedaluwarsa: order otomatis `kedaluwarsa` bila **30 menit** tanpa mitra,
  atau **1 jam sebelum jadwal** untuk order terjadwal.
- Pembayaran: **COD** atau **transfer manual langsung ke rekening mitra**
  (100% ke mitra, tanpa komisi). Bukti transfer wajib diunggah.
- Bukti kerja: **1 foto sebelum + 1 foto sesudah** wajib (watermark teks waktu server +
  kode order; tanpa logo).
- Rating 1–5 + ulasan, hanya dari pelanggan, hanya sekali, tidak bisa diubah.
- Komplain: diajukan sejak `diambil_mitra` hingga 3 hari setelah `selesai`,
  ditangani Admin.
- Fitur perangkat: **Kamera, GPS, SQLite (draft order + cache riwayat),
  Notifikasi lokal (in-app + polling), Konektivitas (`connectivity_plus`)**.
- Peta: **OpenStreetMap (`flutter_map`)** sebagai pelengkap.
- S&K + kebijakan privasi singkat sebagai teks statis di Screen 22, checkbox persetujuan di Screen 3 (Could).
- Target Android minimum: **API 26 (Android 8)**. APK `< 30 MB` (`--split-per-abi`).

### 4.2 Out of Scope (tidak dikerjakan)

- Payment gateway (Midtrans/Xendit/e-wallet integrasi).
- Live GPS tracking streaming & background location service.
- Chat real-time pelanggan–mitra.
- Push notification (FCM) — hanya in-app + local notification.
- Reschedule order.
- Bundling layanan (1 order = 1 layanan + add-on checkbox).
- Dark mode.
- Multi-bahasa.
- Versi iOS.
- Panel web Admin terpisah.
- Mitra favorit / pemilihan mitra tertentu.
- Skor penalti otomatis (penalti = catatan manual yang dilihat Admin).
- **Antrean upload offline** (foto/bukti) — resmi di-drop dari MVP.
- **Logo watermark** — cukup watermark teks waktu + kode order.

---

## 5. User Stories & Prioritas (MoSCoW)

| ID | User Story | Prioritas |
|---|---|---|
| US-01 | Sebagai pelanggan, saya ingin memesan cleaning service dengan memilih layanan & jadwal, agar tidak perlu telepon. | **Must** |
| US-02 | Sebagai pelanggan, saya ingin melihat estimasi harga sebelum konfirmasi, agar tidak kaget biaya. | **Must** |
| US-03 | Sebagai pelanggan, saya ingin melihat bukti foto sebelum/sesudah, agar yakin pekerjaan selesai. | **Must** |
| US-04 | Sebagai mitra, saya ingin melihat order masuk beserta kecamatan dan jarak lokasi dari titik pusat, agar bisa menilai kelayakan sebelum mengambil. | **Should** |
| US-05 | Sebagai mitra, saya ingin mengunggah bukti kerja, agar pelanggan percaya. | **Must** |
| US-06 | Sebagai Admin, saya ingin memverifikasi mitra, agar hanya mitra tepercaya yang melayani. | **Must** |
| US-07 | Sebagai pelanggan, saya ingin memberi rating, agar mitra menjaga kualitas. | **Should** |
| US-08 | Sebagai pelanggan, saya ingin melihat rating mitra (setelah order diambil) di Timeline, agar tahu kualitas mitra. | **Should** |
| US-09 | Sebagai mitra, saya ingin mengambil order tanpa bentrok mitra lain, agar tidak terjadi double-order. | **Must** |
| US-10 | Sebagai mitra, saya ingin mengajukan biaya tambahan dan mendapat persetujuan pelanggan, agar tidak ada sengketa harga. | **Should** |
| US-11 | Sebagai pelanggan, saya ingin membayar via COD atau transfer + upload bukti, agar fleksibel. | **Must** |
| US-12 | Sebagai Admin, saya ingin mengelola layanan & tarif, agar harga selalu terkini. | **Must** |
| US-13 | Sebagai pelanggan, saya ingin membatalkan order sebelum diambil mitra, agar tidak terikat jika berubah pikiran. | **Should** |
| US-14 | Sebagai pelanggan, saya ingin melihat riwayat saat offline, agar tetap punya catatan transaksi. | **Must** |
| US-15 | Sebagai pelanggan, saya ingin mengajukan komplain, agar masalah bisa diselesaikan Admin. | **Should** |

**Prioritas MoSCoW (final):**

| Prioritas | Item |
|---|---|
| **Must** | US-01, 02, 03, 05, 06 (termasuk suspend/aktifkan mitra), 09, 11, 12, **14 (cache riwayat)** |
| **Should** | US-04, 07, 08, 10, 13, 15 |
| **Could** | S&K sebagai screen terpisah |
| **Won't** | Antrean upload offline, reschedule, chat, FCM, dark mode, integrasi e-wallet, logo watermark |

> Fitur perangkat (notifikasi lokal, peta, konektivitas) tidak punya user story sendiri; ketiganya
> mendukung US-01, US-04, US-09, dan US-14. Notifikasi lokal (T19) berprioritas Should.

---

## 6. Alur Utama End-to-End

1. **Auth & Verifikasi**
   - Pelanggan/Mitra daftar via Screen 3 / Screen 4. Admin 1 akun seed.
   - Mitra upload KTP/KTM, foto diri, keahlian, no HP, area layanan,
     **rekening/e-wallet penerima transfer (wajib)**.
   - Mitra `menunggu` verifikasi → hanya melihat layar "Menunggu verifikasi".
   - Admin approve/reject via Screen 19 (alasan wajib bila ditolak).
2. **Order**
   - Pelanggan pilih layanan (Screen 6–7) → isi form (Screen 8): alamat + pin GPS
     + foto lokasi + jadwal (min 2 jam, max 7 hari) + catatan.
   - Sistem hitung estimasi (Screen 9): `(tarif_dasar × faktor_satuan) + add-on`, plus batas maksimal
     biaya jarak. Biaya jarak final dihitung **setelah mitra mengambil order** (dari lokasi mitra, §7.3).
   - Pelanggan konfirmasi → status `menunggu_mitra`.
3. **Ambil Order**
   - Order ditawarkan ke semua mitra online & terverifikasi.
   - Sebelum ambil: mitra hanya lihat layanan, kecamatan/jarak, jadwal, harga.
   - Mitra ambil secara **atomik** (`UPDATE ... WHERE status='menunggu_mitra' AND mitra_id IS NULL`).
   - Saat ambil, aplikasi mengirim GPS mitra; server menghitung `biaya_jarak` dari lokasi mitra ke pelanggan.
   - Setelah ambil: alamat lengkap, no HP, foto lokasi terbuka. Status `diambil_mitra`.
4. **Kerja**
   - Mitra menuju lokasi (`menuju_lokasi`, snapshot GPS) → foto sebelum →
     kerja (`dikerjakan`) → foto sesudah.
   - Bila perlu biaya tambahan: mitra ajukan (maks. 50% estimasi, alasan wajib)
     → pelanggan setujui/tolak (dialog di Screen 10).
5. **Pembayaran**
   - Status `menunggu_pembayaran` dengan harga final.
   - COD: mitra konfirmasi terima tunai. Transfer: pelanggan upload bukti,
     mitra verifikasi (Admin turun tangan bila sengketa).
6. **Selesai & Rating**
   - Status `selesai` → pelanggan beri rating 1–5 + ulasan (sekali, tidak bisa diubah).
   - Riwayat tersimpan di Supabase; versi cache di SQLite.
7. **Komplain & Admin**
   - Komplain diajukan (dialog di Screen 10/13) sejak `diambil_mitra` s.d. 3 hari setelah `selesai`.
   - Admin tangani: tolak, peringatan/suspend mitra, koreksi harga/refund
     (uang di luar aplikasi), atau tandai dispute.

---

## 7. Aturan Bisnis & Validasi

### 7.1 Status Order

```text
draft (hanya SQLite) → menunggu_mitra → diambil_mitra → menuju_lokasi → dikerjakan
→ menunggu_pembayaran → selesai
cabang: dibatalkan_pelanggan | kedaluwarsa | dispute
```

- `draft` hanya ada di SQLite (client), tidak masuk tabel `orders`.
- `dispute` hanya ditetapkan Admin dari komplain, dapat terjadi dari `diambil_mitra` s.d. `selesai`.
- `dibatalkan_mitra` **bukan status tersimpan**: aksi ini mengembalikan order ke
  `menunggu_mitra` dan dicatat di riwayat + log pembatalan mitra.


### 7.2 Validasi Kunci
- **Jadwal:** min. 2 jam dari `now`, maks. 7 hari ke depan (min. 2 jam menjamin jendela kedaluwarsa 30 menit tidak berbenturan dengan aturan 1 jam sebelum jadwal).
- **Radius:** jarak garis lurus dari titik pusat (Kampus Undiksha) ≤ 10 km (ditolak di form bila lebih; dicek ulang di RPC `buat_order`).
- **Biaya jarak:** dihitung dari **lokasi mitra** ke lokasi pelanggan saat mitra mengambil order (§7.3): `min(Rp20.000, max(0, ceil(jarak_mitra_km) − 3) × Rp2.000)`; 3 km pertama gratis.
- **Anti double-order:** update atomik + constraint DB.
- **Mitra hanya bisa ambil order** jika `is_verified = true` AND `is_online = true` AND `is_suspended = false`, dan GPS aktif (lokasi mitra wajib dikirim saat ambil).
- **Pembatalan pelanggan:** hanya saat `draft` atau `menunggu_mitra`.
- **Pembatalan mitra:** boleh dengan alasan wajib, **hanya pada `diambil_mitra`
  atau `menuju_lokasi`** (setelah `dikerjakan` tidak bisa batal) → order kembali ke
  `menunggu_mitra`, tercatat di `order_status_history` dan `mitra_cancel_log`,
  catatan terlihat Admin. Data mitra pada order (`mitra_id`, lokasi, jarak, biaya jarak) di-reset;
  mitra berikutnya menghitung ulang biaya jarak dari lokasinya.
- **Kedaluwarsa:** 30 menit tanpa mitra / 1 jam sebelum jadwal (dihitung ulang bila order kembali ke `menunggu_mitra`).
- **Biaya tambahan:** diajukan 1× per order saat `dikerjakan`, maks. 50% dari `estimasi_harga`, alasan wajib,
  wajib diputuskan pelanggan sebelum `menunggu_pembayaran`. Ditolak, atau tidak dijawab 30 menit
  (otomatis ditolak) → tanpa biaya tambahan.
- **Pembayaran:** COD (dikonfirmasi mitra) atau transfer manual (bukti foto
  wajib; diverifikasi mitra; Admin bila sengketa).
- **Rating:** 1× per order, hanya setelah `selesai`, tidak bisa diubah.
- **Komplain:** jendela waktu `diambil_mitra` s.d. `selesai + 3 hari` (satu-satunya jalur pelanggan bila mitra tidak datang).
- **Bukti kerja:** pindah ke `dikerjakan` mensyaratkan `foto_sebelum_url`; pindah ke `menunggu_pembayaran` mensyaratkan `foto_sesudah_url`.
- **Angka harga:** bersih, tanpa PPN, tanpa potongan platform.

### 7.3 Perhitungan Harga

Biaya jarak **bergantung pada lokasi mitra**, sehingga baru pasti setelah mitra mengambil order.

```text
estimasi_harga = (tarif_dasar × faktor_satuan) + Σ add-on terpilih          (Screen 9)

biaya_jarak    = min( biaya_jarak_maks,
                      max(0, ceil(jarak_mitra_km) − 3) × 2000 )             (server, saat mitra ambil order)

harga_final    = estimasi_harga + biaya_jarak + biaya_tambahan (hanya bila disetujui pelanggan)
```

- `faktor_satuan`: per_order=1, per_jam=durasi, per_m2=luas.
- `jarak_mitra_km` = jarak **garis lurus** antara GPS mitra saat menekan "Ambil Order" dan pin GPS pelanggan, dihitung di server (RPC `ambil_order`).
- **Pembulatan:** `jarak_mitra_km` dibulatkan **ke atas ke km penuh** (5,43 km → 6 km). 3 km pertama gratis, Rp2.000 per km berikutnya.
- `biaya_jarak_maks` = **Rp20.000** (di `app_settings`, bisa diubah). Screen 9 menampilkan batas ini agar pelanggan tahu total maksimal sebelum konfirmasi.
- Sebelum ada mitra, `biaya_jarak` = 0 dan `harga_final` = `estimasi_harga`. Bila mitra batal, nilai di-reset dan dihitung ulang oleh mitra berikutnya.
- Titik pusat Kampus Undiksha **hanya** untuk batas radius 10 km (§7.2), tidak dipakai untuk biaya.
- Contoh: Bersih Kost Rp60.000 + add-on kulkas Rp30.000 → `estimasi_harga` Rp90.000. Mitra berjarak 5,43 km → 6 km → (6 − 3) × 2.000 = Rp6.000 → `harga_final` Rp96.000. Total maksimal di Screen 9: Rp90.000 + Rp20.000 = Rp110.000.

**Tarif dummy (bisa diubah Admin):**

| Layanan | Satuan | Tarif dasar |
|---|---|---|
| Bersih Kost | per_order | Rp60.000 |
| Bersih Rumah | per_jam | Rp40.000 |
| Cuci Jendela/Kaca | per_order | Rp50.000 |
| Deep Cleaning | per_m2 | Rp5.000 |
| Cuci Sofa & Karpet | per_order | Rp100.000 |

**Add-on dummy:** jendela +Rp15.000, kulkas +Rp30.000, oven +Rp25.000,
kamar mandi tambahan +Rp20.000.

---

## 8. Kriteria Sukses (Acceptance Criteria Utama)

| Tujuan | Kriteria Terukur |
|---|---|
| Order < 2 menit | Dari tap "Pesan Layanan" sampai status `menunggu_mitra` < 120 detik pada jaringan normal |
| 100% foto sebelum/sesudah | Semua order `selesai` memiliki `foto_sebelum_url` dan `foto_sesudah_url` non-null |
| Anti double-order | Uji 2 akun mitra klik "Ambil" bersamaan → 1 sukses, 1 ditolak dengan pesan jelas |
| Bukti kerja | Foto memiliki watermark waktu + kode order (`CG-YYYY-NNNN`) |
| Kualitas kode | Semua screen menangani loading, empty, error+retry; validasi form aktif; tanpa secret di repo |
| Pemahaman tanpa AI | Setiap anggota menjelaskan alur `UI → Provider → Repository → DB` modulnya & ubah kecil di tempat 3–5 menit |

---

## 9. Batasan Teknis & Keamanan

- **Arsitektur:** Flutter, `Provider` + `Repository`, Supabase (Auth, Postgres,
  Storage, RLS), SQLite (`sqflite`).
- **Kredensial:** `--dart-define` untuk `SUPABASE_URL` & `SUPABASE_ANON_KEY`.
  Dilarang hardcode di kode atau di `docs/ai-log/`. `.env` (jika dipakai) masuk
  `.gitignore`.
- **Storage private + signed URL** untuk `mitra-docs`, `order-photos`,
  `payment-proofs`.
- **Akses data sensitif:**
  - Foto KTP: hanya Admin & pemilik.
  - Bukti transfer: hanya pelanggan pemilik order, mitra order tsb, Admin.
  - Alamat lengkap/no HP/foto lokasi: **baru terlihat mitra setelah `diambil_mitra`**
    (sebelum itu mitra hanya membaca view `orders_public` berisi kolom non-sensitif).
- **No live tracking, no background location** — hanya snapshot GPS saat `menuju_lokasi`.
- **Notifikasi:** in-app + local notification via polling. Keterbatasan: hanya
  muncul saat app berjalan (didokumentasikan jujur).
- **Offline:** draft order & cache riwayat di SQLite.
- **Keamanan GitHub:** tidak ada API key, token, password, atau URL rahasia
  di repo maupun di `docs/ai-log/`.
- **Target APK:** Android API 26+, `< 30 MB` (`--split-per-abi`).

---

## 10. Asumsi, Risiko, dan Mitigasi

### 10.1 Asumsi
- Tarif layanan & add-on dummy, dapat diubah Admin via Screen 20.
- Pengguna HP Android 8+ dengan kamera & GPS.
- Pengujian dengan data dummy & simulasi 3 peran; uji lapangan mitra nyata = bonus.
- Titik pusat tetap (hanya untuk batas radius): Kampus Undiksha, Jl. Udayana No.11 Singaraja (koordinat awal di `ARCHITECTURE.md` §5.12; **TODO: Kara memverifikasi di Google Maps sebelum seed, T03a**).
- `biaya_jarak_maks` Rp20.000 adalah asumsi awal; bisa diubah di `app_settings` tanpa mengubah kode.

### 10.2 Risiko & Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| **Waktu hanya 3 hari (Kamis–Sabtu)** | Fitur belum selesai saat deadline | Jam kerja efektif hanya Kamis & Jumat s.d. 18.00 dan Sabtu s.d. 14.00. Terapkan urutan pengorbanan **sejak hari pertama**: (1) drop antrean upload offline → (2) layanan jadi 3 → (3) drop logo watermark & banyak foto → (4) tunda Monitoring & Komplain, Pendapatan Mitra, Lupa Password → (5) Biaya Tambahan, Rating, Notifikasi lokal (US-10 dan US-07 turun menjadi "tidak selesai" dan dicatat di sini). Jangan korbankan draft offline, cache riwayat, anti double-order |
| **Anggota tidak paham kode saat presentasi** | Nilai individu turun (30% bobot) | Satu PR = satu fitur; ketua review semua PR; pembuat PR wajib jelaskan 1 fungsi; rutin saling jelaskan kode; dilarang one-shot prompt |
| Supabase down saat demo | Demo gagal | Rekaman video demo sebagai cadangan; siapkan data seed lokal |
| APK gagal build H-1 | Tidak bisa submit | Build APK pertama **Jumat sore (maks. 18.00)**, bukan Sabtu; simpan `.keystore` di luar repo |
| Deadline mepet & upload E-Learning bermasalah | Submit telat | Target submit internal **Sabtu 19 pukul 13.00 WITA** (batas jam kerja 14.00; cadangan darurat s.d. 20.00); upload bertahap: dokumen → repo → APK → video |
| Double-order saat demo | Gagal acceptance criteria | Uji khusus 2 akun mitra bersamaan di hari Jumat |

---

## 11. Pembagian Tugas & Rencana Kerja

Dipindahkan ke dokumen terpisah agar PRD hanya memuat kebutuhan produk:

- `docs/TASKS.md` — PIC per screen, tugas non-kode tiap anggota, task ber-ID dan status.
- `docs/RENCANA_KERJA.md` — jadwal per hari, checkpoint merge, jalur minimum, urutan pengorbanan.

Dasar waktu: **3 hari efektif** (Kamis 17, Jumat 18, Sabtu 19 Desember 2026);
Kamis & Jumat s.d. 18.00 WITA, Sabtu s.d. 14.00 WITA, Minggu libur.

---

## 12. Referensi

- `docs/ARCHITECTURE.md` — skema tabel, RLS, state machine, screen, fitur perangkat.
- `docs/TASKS.md` — pembagian tugas, breakdown task ber-ID, dan status.
- `docs/RENCANA_KERJA.md` — jadwal per hari dan checkpoint.
- `AGENTS.md` — aturan kerja agen AI + aturan AI-log otomatis.
- `docs/ai-log/<NIM>.md` — jejak prompt & verifikasi mahasiswa.
- `docs/FORM_RANCANGAN.md` — salinan Form 1–6 worksheet.
- `docs/DESIGN_SYSTEM.md` — panduan visual, warna, tipografi, spacing, komponen reusable, watermark.
- `docs/input/ide.md` — ide awal kelompok (bukti proses, bukan acuan final).

---

## 13. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.0 | 17 Des 2026 | Dokumen awal berdasarkan diskusi kelompok & klarifikasi | Tim |
| 1.1 | 17 Des 2026 | Q10 terisi (3 hari); US-14 = Must; rekening mitra wajib; antrean upload offline resmi drop; logo watermark drop; tambah Rencana Kerja 3 Hari; risiko waktu diperbarui | Tim |
| 1.2 | 17 Des 2026 | Pembagian modul & rencana kerja dipindah ke `TASKS.md` dan `RENCANA_KERJA.md`; titik pusat = Kampus Undiksha; jam kerja (Kamis–Jumat s.d. 18.00, Sabtu s.d. 14.00, Minggu libur) dan target submit internal Sabtu 13.00; pembatalan mitra hanya sampai `menuju_lokasi`; draft hanya di SQLite; sinkron dengan ARCHITECTURE/AGENTS/ide | Tim |
| 1.3 | 17 Des 2026 | Biaya jarak dihitung dari **lokasi mitra** (dibulatkan ke atas ke km, maks. Rp20.000, dihitung server saat ambil order); titik pusat hanya batas radius; jadwal min. 2 jam; komplain dibuka sejak `diambil_mitra`; `is_suspended` masuk syarat ambil order; suspend mitra = Must; logo watermark dihapus dari §4.1; biaya tambahan: timeout 30 menit; bukti foto jadi syarat transisi; urutan pengorbanan diselaraskan dengan RENCANA_KERJA | Tim |
