# CleanGo Buleleng

Aplikasi pemesanan **cleaning service on-demand terverifikasi** untuk mahasiswa kost, pekerja, dan rumah tangga
di Buleleng. Dibuat dengan Flutter (Android, minimum API 26) dengan backend Supabase dan SQLite lokal.

**Kelompok CleanGo — Kelas 5A** · Dosen: Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. · TA: Made Yuda Sadewa, S.Pd.

| Anggota | NIM | GitHub |
|---|---|---|
| I Kadek Dwi Bajaskara (Ketua) | 2415051068 | @dwibajaskara-sys |
| Syaeful Darmawan | 2415051059 | @Syaeful02 |
| Ketut Rona Dino | 2415051108 | @ketutronadino-wq |

## Fitur Utama

- **Pelanggan:** pesan layanan (alamat + pin GPS, foto lokasi, jadwal), estimasi harga transparan, pantau status order, bayar COD/transfer manual, beri rating.
- **Mitra cleaner:** daftar dengan verifikasi dokumen, ambil order (anti double-order), foto sebelum/sesudah ber-watermark, ajukan biaya tambahan, lihat pendapatan.
- **Admin:** verifikasi dan suspend mitra, kelola layanan dan tarif, pantau transaksi, tangani komplain.
- Biaya jarak dihitung dari lokasi mitra ke pelanggan (3 km pertama gratis, Rp2.000/km, maks. Rp20.000).

## Dokumentasi

| Dokumen | Isi |
|---|---|
| [`docs/PRD.md`](docs/PRD.md) | Kebutuhan produk, user story, aturan bisnis |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Skema database, RLS, RPC, state machine, struktur folder |
| [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) | Warna, tipografi, komponen reusable |
| [`docs/TASKS.md`](docs/TASKS.md) | Pembagian tugas dan status |
| [`docs/RENCANA_KERJA.md`](docs/RENCANA_KERJA.md) | Jadwal dan checkpoint |
| [`docs/FORM_RANCANGAN.md`](docs/FORM_RANCANGAN.md) | Salinan Form 1–6 worksheet |
| [`docs/input/ide.md`](docs/input/ide.md) | Ide awal (bukti proses) |
| [`docs/ai-log/`](docs/ai-log/) | Jejak penggunaan AI per anggota |
| [`AGENTS.md`](AGENTS.md) | Aturan kerja agen AI |

## Menjalankan

Prasyarat: Flutter SDK, Android device/emulator (API 26+), project Supabase milik tim.

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=dart_defines.json
```

Salin `dart_defines.example.json` menjadi `dart_defines.json`, lalu isi URL
Supabase dan anon key milik tim di file lokal tersebut. Untuk panel akun demo
saat debug, ganti nilai `DEMO_*_PASSWORD` dengan password user Auth yang dibuat
di Dashboard. Email demo harus sama dengan email pada user Auth. **Jangan commit
`dart_defines.json` atau `.env`.** Jangan pernah memasukkan `service_role` key
ke aplikasi.

## Build APK

```bash
flutter build apk --release --dart-define-from-file=dart_defines.json
```

`dart_defines.json` berisi konfigurasi lokal dan diabaikan Git. `service_role`
key tidak boleh digunakan di aplikasi.

## Tautan Pengumpulan

- APK rilis: _(diisi di T31/T32)_
- Video demo: _(diisi di T30/T31)_
