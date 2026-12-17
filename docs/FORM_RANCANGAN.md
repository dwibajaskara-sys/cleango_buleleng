# FORM_RANCANGAN.md — Salinan Form Rancangan Worksheet

| | |
|---|---|
| Versi | 1.0 (draf) |
| Terakhir diperbarui | 17 Desember 2026 |
| PIC | Syaeful Darmawan (T29) |
| Sumber | `PRD.md` v1.3 (Form 3), `ARCHITECTURE.md` v1.3 dan `TASKS.md` v1.1 (Form 4) |

> Form 3 dan Form 4 di bawah **disalin otomatis** dari PRD §5 dan ARCHITECTURE §3 supaya identik.
> Bila PRD atau ARCHITECTURE berubah, salin ulang bagian ini.
> **Form 1, 2, 5, dan 6** belum diisi: struktur lembar kerja dosen belum tersedia saat dokumen ini dibuat.
> Syaeful menyalin isinya dari worksheet (T29); bagian identitas di Form 1 sudah diisi dari data proyek.

---

## Form 1 — Identitas Kelompok

| Komponen | Detail |
|---|---|
| Kelompok / Kelas | Kelompok CleanGo — Kelas 5A |
| Ketua | I Kadek Dwi Bajaskara (2415051068, @dwibajaskara-sys) |
| Anggota 1 | Syaeful Darmawan (2415051059, @Syaeful02) |
| Anggota 2 | Ketut Rona Dino (2415051108, @ketutronadino-wq) |
| Aplikasi | CleanGo Buleleng — Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi |
| Repository | https://github.com/dwibajaskara-sys/cleango_buleleng |
| Dosen Pengampu | Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. |
| Teaching Assistant | Made Yuda Sadewa, S.Pd. |

## Form 2 — [Isi dari worksheet dosen]

## Form 3 — User Story, Prioritas, dan Di Luar Ruang Lingkup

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

**Prioritas (PRD §5):** Must: US-01, 02, 03, 05, 06, 09, 11, 12, 14 · Should: US-04, 07, 08, 10, 13, 15.

**Di luar ruang lingkup (PRD §4.2):** payment gateway, live GPS tracking, chat real-time, FCM, reschedule, bundling, dark mode, multi-bahasa, iOS, panel web admin, mitra favorit, skor penalti otomatis, antrean upload offline, logo watermark.

## Form 4 — Daftar 22 Screen

| No | Screen | Isi utama | PIC | Task | Prioritas |
|---|---|---|---|---|---|
| 1 | Splash + Cek Sesi | Semua | Kara | T05 | Must |
| 2 | Login | Semua | Kara | T06 | Must |
| 3 | Register Pelanggan | Pelanggan | Kara | T07 | Must |
| 4 | Register Mitra + Upload Dokumen | Mitra | Kara | T08 | Must |
| 5 | Lupa Password | Semua | Kara | T09 | Should |
| 6 | Home Pelanggan | Pelanggan | Syaeful | T11 | Must |
| 7 | Detail Layanan | Pelanggan | Syaeful | T12 | Must |
| 8 | Form Order + Pin GPS + Upload Foto | Pelanggan | Syaeful | T13 | Must |
| 9 | Ringkasan Estimasi Harga | Pelanggan | Syaeful | T14 | Must |
| 10 | Timeline Status Order | Pelanggan | Syaeful | T15 | Must |
| 11 | Pembayaran COD / Transfer + Upload Bukti | Pelanggan | Syaeful | T16 | Must |
| 12 | Rating & Ulasan | Pelanggan | Syaeful | T17 | Should |
| 13 | Riwayat Order Pelanggan | Pelanggan | Syaeful | T18 | Must |
| 14 | Dashboard Mitra (Online/Offline) | Mitra | Rona | T21 | Must |
| 15 | Detail Order Mitra + Ambil Order | Mitra | Rona | T22 | Must |
| 16 | Halaman Kerja: Upload Sebelum/Sesudah | Mitra | Rona | T23 | Must |
| 17 | Ajukan Biaya Tambahan | Mitra | Rona | T24 | Should |
| 18 | Pendapatan, Rating & Riwayat Mitra | Mitra | Rona | T25 | Should |
| 19 | Admin: Verifikasi Mitra | Admin | Rona | T26 | Must |
| 20 | Admin: Kelola Layanan & Tarif | Admin | Rona | T27 | Must |
| 21 | Admin: Monitoring Transaksi & Komplain | Admin | Rona | T28 | Should |
| 22 | Profil & Pengaturan | Semua | Kara | T10 | Must |

Peran pengguna tiap screen: lihat `ARCHITECTURE.md` §3 (kolom peran).

## Form 5 — [Isi dari worksheet dosen]

## Form 6 — [Isi dari worksheet dosen]
