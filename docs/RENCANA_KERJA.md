# RENCANA_KERJA.md — Jadwal Pengerjaan CleanGo Buleleng

| | |
|---|---|
| Versi | 1.1 |
| Terakhir diperbarui | 17 Desember 2026 |
| Acuan | `PRD.md` v1.3, `TASKS.md` (ID task, PIC) |

> Dokumen ini hanya mengatur **kapan**. Siapa mengerjakan apa ada di `TASKS.md`.
> Kebutuhan produk ada di `PRD.md`.

---

## 1. Dasar Waktu

| Hari | Tanggal | Jam kerja | Fokus |
|---|---|---|---|
| Kamis | 17 Des 2026 | s.d. 18.00 WITA | Fondasi |
| Jumat | 18 Des 2026 | s.d. 18.00 WITA | Fitur inti, **code freeze 18.00** |
| Sabtu | 19 Des 2026 | s.d. 14.00 WITA | Uji, perbaikan, rilis, video, laporan, **submit** |
| Minggu | 20 Des 2026 | Libur | Tidak dijadwalkan |

- **Target submit internal: Sabtu 13.00 WITA.** Pukul 13.00–14.00 = buffer. Setelah 14.00 sampai 20.00 hanya cadangan darurat.
- Jam pada tabel di bawah mengasumsikan mulai kerja **08.00**. Bila mulai lebih siang, geser CP yang terdampak (CP1 dan CP2 tidak boleh melewati 18.00 hari yang sama; jika ragu, gabungkan keduanya).
- Kapasitas sangat ketat: 22 screen dalam ±2,5 hari kerja. Karena itu ada **jalur minimum** (bagian 5).

---

## 2. Checkpoint Merge

Merge ke `main` hanya terjadi pada checkpoint (kecuali perbaikan darurat atas izin Ketua).
Sebelum CP: PR sudah dibuka, `flutter analyze` bersih, diuji di HP.

| CP | Waktu | Syarat lulus |
|---|---|---|
| **CP0** | Kamis 09.30 | Repo live, 2 collaborator ditambahkan, skeleton `flutter run` jalan (T01, T02) |
| **CP1** | Kamis 12.00 | Core + models + `database_helper` (T04; token tema, widget, dan model sudah dibagikan lewat K1 10.30); skema DB + RLS dasar + seed layanan (T03a); T19, T20 sudah berstatus PR (merge di CP2) |
| **CP2** | Kamis 17.00 | T03 selesai (view, RPC, trigger, bucket, akun Admin); Splash & Login jalan (T05, T06); Home & Detail Layanan (T11, T12); notifikasi & watermark (T19, T20); Kelola Layanan (T27) |
| **CP3** | Jumat 12.00 | Register Pelanggan/Mitra/Lupa Password (T07–T09); Form Order & Estimasi (T13, T14); Riwayat (T18); Dashboard Mitra & Ambil Order (T21, T22). **Sudah bisa 1 order dari pelanggan sampai diambil mitra** |
| **CP4** | Jumat 17.00 | Semua screen yang terkejar sudah merge (T10, T15–T17, T23–T26, T28); APK v0.9 dibuild; draf laporan & skrip video siap. **Code freeze 18.00** |
| **CP5** | Sabtu 10.00 | Uji E2E 3 skenario selesai; bug `Must` sudah merge; fitur baru **dilarang** |
| **CP6** | Sabtu 12.00 | APK `v1.0.0` rilis di GitHub; video selesai; laporan final; README & ai-log lengkap |

---

## 3. Jadwal Per Hari

### Hari 1 — Kamis 17 Desember: Fondasi

| Waktu | Kara | Syaeful | Rona |
|---|---|---|---|
| 08.00–09.30 | **T01, T02**: project + repo (CP0) | Siapkan Flutter & HP debug, baca PRD/ARCH/TASKS, buat `ai-log`; mulai **T29** (kerangka laporan, Form 1–3) | Siapkan Flutter & HP debug, baca dokumen, buat `ai-log`; mulai **T30** (draf skrip video) |
| 09.30–12.00 | **T04** core + models (bagian K1 dulu); **T03a** skema, RLS dasar, seed layanan | **T11** UI Home (data mock dulu) | **T20** watermark; **T19** notification service (keduanya hanya butuh `pubspec`, bukan model) |
| **K1 10.30** | Kara push branch `feat/core-foundation` berisi token tema, 13 widget, 14 model, route + placeholder. Semua anggota menggabungkan branch itu ke branch kerjanya | `git merge` K1 | `git merge` K1 |
| **CP1 12.00** | merge | merge | merge |
| 13.00–17.00 | **T06**, **T05**; **T03b** view, RPC, trigger, bucket, akun Admin | **T12**; sambungkan T11 ke seed; **T18** UI + cache SQLite | **T27** Kelola Layanan; mulai **T21** (mock `orders_public`) |
| **CP2 17.00** | review & merge | merge | merge |
| 17.00–18.00 | Review PR, update `TASKS.md`, ai-log | ai-log, update status | ai-log, update status |

### Hari 2 — Jumat 18 Desember: Fitur Inti

| Waktu | Kara | Syaeful | Rona |
|---|---|---|---|
| 08.00–12.00 | **T07, T08, T09** | **T13** Form Order (+draft SQLite), **T14** Estimasi | **T21** selesai (data nyata), **T22** Ambil Order atomik |
| **CP3 12.00** | review & merge; **cek limpahan** | merge | merge |
| 13.00–17.00 | **T10**; draf **T31** README; siapkan akun mitra B untuk T35; ambil limpahan (TASKS §6) bila perlu | **T15** Timeline (+dialog), **T16** Pembayaran, **T17** Rating | **T23** Halaman Kerja, **T26** Verifikasi Mitra, **T24**; lalu **T25** dan **T28** hanya bila terkejar (cek 15.00; jika belum, limpahan ke Kara) |
| **CP4 17.00** | review & merge | merge | merge |
| 17.00–18.00 | **T32** build APK v0.9; **T35** uji 2 akun mitra bersamaan (bersama Rona) | Lengkapi draf **T29** dengan tangkapan layar APK v0.9 | **T35**; finalkan skrip **T30** |
| **18.00** | **CODE FREEZE** | | |

### Hari 3 — Sabtu 19 Desember: Uji, Rilis, Submit

| Waktu | Kegiatan | PIC |
|---|---|---|
| 08.00–10.00 | **T34** uji E2E 3 skenario di HP fisik (bagian 4); catat bug; perbaiki bug `Must` di modul masing-masing | Semua |
| **CP5 10.00** | Merge perbaikan, **freeze final** | Kara |
| 10.00–11.00 | **T32** build APK final + GitHub Release `v1.0.0` | Kara |
| 10.30–12.00 | **T30** rekam video dengan APK final (3 skenario, pembagian tugas, tiap anggota ±1 menit menjelaskan modulnya) | Rona (anggota lain tampil) |
| 10.30–12.00 | **T29** finalkan laporan PDF (Worksheet + Form 1–6) dengan tangkapan layar APK final | Syaeful |
| 10.30–12.00 | **T31** README final, `TASKS.md` semua DONE/dicatat, tautan APK/video; **T38** ai-log lengkap | Kara + semua |
| **CP6 12.00** | Semua artefak siap | Semua |
| 12.00–12.45 | **T36** latihan presentasi tanpa AI: tiap anggota jelaskan alur `UI → Provider → Repository → DB` modulnya + ubah kecil | Semua |
| 12.45–13.00 | **T37** submit E-Learning: PDF laporan, tautan repo, tautan APK, tautan video | Kara |
| **13.00** | **TARGET SUBMIT** | |
| 13.00–14.00 | Buffer (cek tautan bisa dibuka tanpa login, ulang upload bila gagal) | Semua |

---

## 4. Tiga Skenario Uji End-to-End (T34)

| # | Skenario | Inti yang diperiksa |
|---|---|---|
| S1 | **Alur utama:** pelanggan daftar → order (GPS, foto, estimasi) → mitra ambil → menuju lokasi → foto sebelum → kerja → foto sesudah → bayar COD → rating | Order < 2 menit, foto ber-watermark, status timeline, harga benar (biaya jarak dari lokasi mitra, dibulatkan ke atas, maks. Rp20.000; `harga_final` = estimasi + biaya jarak) |
| S2 | **Anti double-order & pembatalan:** 2 mitra "Ambil" bersamaan (hanya 1 sukses); mitra batal → kembali `menunggu_mitra`; pelanggan batal saat `menunggu_mitra`; biaya tambahan disetujui/ditolak | Pesan "Order sudah diambil mitra lain", log pembatalan tercatat; biaya jarak di-reset; komplain bisa diajukan sejak `diambil_mitra`; biaya tambahan tak dijawab 30 menit → otomatis ditolak |
| S3 | **Admin & offline:** mitra baru daftar → Admin approve/reject (alasan wajib); Admin kelola layanan; komplain ditanggapi; matikan internet → draft order & riwayat masih ada, banner offline, tombol kirim nonaktif | RLS, verifikasi, SQLite |

---

## 5. Jalur Minimum & Urutan Pengorbanan

Jika di **CP3** atau **CP4** waktu tidak cukup, korbankan **dari atas ke bawah**, jangan sebaliknya:

| Urutan | Dikorbankan | Dampak |
|---|---|---|
| 1 | Antrean upload offline (sudah resmi drop) | — |
| 2 | Layanan dari 5 menjadi 3 (Bersih Kost, Bersih Rumah, Deep Cleaning) — cukup ubah `aktif` di seed | Tidak mengubah struktur data |
| 3 | Logo watermark & multi-foto (sudah resmi drop) | — |
| 4 | T28 Monitoring & Komplain, T25 Pendapatan Mitra, T09 Lupa Password (T28 dan T25 lebih dulu dilimpahkan ke Kara, TASKS §6) | Screen tersisa ≥ 15 (syarat minimum) |
| 5 | T24 Biaya Tambahan, T17 Rating, T19 Notifikasi lokal | US-10, US-07 diturunkan ke "tidak selesai", dicatat di PRD |

**Jangan dikorbankan (inti Must):** anti double-order (T22), draft offline (T13), cache riwayat (T18), foto sebelum/sesudah + watermark (T20, T23), verifikasi mitra (T26), pembayaran (T16), dan seluruh fondasi T01–T04.

**Jalur minimum 15 screen:** 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 13, 14, 15, 16, 22 (+19, 20 agar mitra bisa diverifikasi dan layanan dikelola).

---

> Urutan pengorbanan ini juga tercatat di `PRD.md` §10.2.

---

## 6. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.0 | 17 Des 2026 | Dokumen awal | Tim |
| 1.1 | 17 Des 2026 | Titik kontrak K1 (Kamis 10.30); T19/T20 tidak menunggu T04; T25/T28 berstatus "bila terkejar"; skenario uji memuat biaya jarak dari lokasi mitra, reset pembatalan, dan timeout biaya tambahan; sinkron PRD v1.3 | Tim |
