# AGENTS.md — Aturan Kerja Agen AI
## CleanGo Buleleng — Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi

> Versi 1.1 — 17 Desember 2026 (sinkron dengan PRD v1.3 dan ARCHITECTURE v1.3)

> Dokumen ini adalah kontrak kerja antara seluruh anggota kelompok dan agen AI
> yang digunakan. Semua anggota WAJIB membaca dan mematuhi aturan ini sebelum
> menulis kode atau meminta bantuan AI.
>
> **PIC:** Ketua Kelompok — **semua anggota wajib patuh.**

---

## 1. Identitas Proyek

| Item | Keterangan |
|---|---|
| Nama Aplikasi | **CleanGo Buleleng** |
| Deskripsi | Aplikasi pemesanan cleaning service on-demand terverifikasi |
| Studi Kasus | Mahasiswa kost, pekerja, dan rumah tangga di Buleleng kesulitan mendapatkan jasa cleaning service yang terpercaya, cepat, dan transparan |
| Platform | Flutter (Android, minimum API 26) |
| Backend | **Supabase** (Auth, Postgres, Storage, RLS) |
| Database Lokal | **SQLite** (draft order, cache riwayat) |
| Kelompok / Kelas | Kelompok CleanGo — Kelas 5A |
| Ketua | **I Kadek Dwi Bajaskara** — 2415051068 — @dwibajaskara-sys |
| Anggota | **Syaeful Darmawan** — 2415051059 — @Syaeful02 |
| | **Ketut Rona Dino** — 2415051108 — @ketutronadino-wq |
| Repository | https://github.com/dwibajaskara-sys/cleango_buleleng |
| Dosen Pengampu | Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. |
| Teaching Assistant | Made Yuda Sadewa, S.Pd. |

---

## 2. Arsitektur Wajib

Semua kode HARUS mengikuti arsitektur berikut. Rincian lengkap (skema, RLS, state
machine, struktur folder) ada di `docs/ARCHITECTURE.md` dan **itu yang berlaku**.

```text
Screen (widget)  →  Provider (ChangeNotifier)  →  Repository  →  Data Source (Supabase / SQLite)
```

**Aturan lapisan:**
1. **Screen** hanya menampilkan UI dan memanggil Provider. Dilarang memanggil Supabase/SQLite langsung.
2. **Provider** menyimpan state (`loading`, `empty`, `error`, `data`) dan memanggil Repository.
3. **Repository** satu-satunya tempat yang bicara dengan Supabase atau SQLite. Mengubah data mentah menjadi model di `lib/models/`.
4. **Model** punya `fromJson` / `toJson`. Dilarang membuat model baru atau mengubah skema tanpa lewat Ketua.
5. Setiap screen wajib menangani **loading, empty, error + retry**, dan semua form wajib **validasi** (`core/utils/validators.dart`).
6. Nama file `snake_case`, kelas `PascalCase`, variabel `camelCase`. Teks UI berbahasa Indonesia.

**Paket yang disetujui** (menambah paket baru = minta Ketua, karena `pubspec.yaml` hanya diubah Ketua):
`provider`, `supabase_flutter`, `sqflite`, `path`, `path_provider`, `image_picker`,
`geolocator`, `flutter_map`, `latlong2`, `flutter_local_notifications`,
`connectivity_plus`, `intl`, `url_launcher`, `image`.

---

## 3. Dokumen Acuan & Urutan Prioritas

Jika dua dokumen bentrok, ikuti urutan ini lalu perbaiki dokumen yang kalah:

1. `docs/PRD.md` (kebutuhan produk)
2. `docs/ARCHITECTURE.md` (keputusan teknis)
3. `docs/DESIGN_SYSTEM.md` (visual dan komponen UI; tidak boleh mengubah kebutuhan produk)
4. `AGENTS.md` (aturan kerja ini)
5. `docs/input/ide.md` (ide awal, hanya bukti proses)

`docs/TASKS.md` dan `docs/RENCANA_KERJA.md` mengatur **siapa dan kapan**; keduanya
tidak boleh mengubah kebutuhan produk.

**Agen AI wajib** membaca PRD, ARCHITECTURE, DESIGN_SYSTEM, dan baris task terkait di `TASKS.md`
sebelum menulis kode. Bila menemukan bentrok atau kebutuhan yang belum jelas, agen
**bertanya dulu**, tidak mengarang.

---

## 4. Aturan Penggunaan AI

**Dilarang:**
- **One-shot prompt**: meminta AI membuat satu modul/fitur utuh sekaligus tanpa dipahami.
- Meng-commit kode yang pemiliknya tidak bisa menjelaskan.
- Memasukkan secret (URL project, anon key, token, password, isi `.env`) ke prompt, kode, atau ai-log.
- Mengubah file di luar tanggung jawab sendiri (lihat `TASKS.md`), terutama `models/`, `core/`, `supabase/`, `pubspec.yaml`.
- Mengubah skema database, RLS, atau aturan bisnis tanpa persetujuan Ketua dan pembaruan dokumen.

**Wajib:**
- Satu prompt = satu ID task (atau bagian kecil dari satu task, mis. hanya Provider).
- Minta AI menjelaskan kode yang dihasilkan, lalu **baca dan uji sendiri** di HP fisik.
- Minta AI menyiapkan minimal **1 kasus uji negatif** (input kosong, offline, dobel ambil order).
- Ubah sedikitnya satu bagian kode dengan tangan sendiri dan catat di ai-log, agar benar-benar dipahami.

---

## 5. Aturan AI-Log

Setelah **setiap task selesai**, satu entri ditambahkan di **bagian bawah** `docs/ai-log/<NIM>.md`
milik anggota yang bekerja. **Append, jangan hapus atau menimpa catatan lama.**

| Anggota | File |
|---|---|
| I Kadek Dwi Bajaskara | `docs/ai-log/2415051068.md` |
| Syaeful Darmawan | `docs/ai-log/2415051059.md` |
| Ketut Rona Dino | `docs/ai-log/2415051108.md` |

**Format wajib (urutan tetap):**

```markdown
## 2026-12-18 | T13 - Form Order + GPS + Upload Foto

**Prompt Asli:**
> buatkan form order pelanggan dengan pin GPS, upload foto, dan estimasi harga...

**Tindakan Agen:**
- Menambahkan `OrderFormScreen`, `OrderProvider`, `OrderRepository`
- Validasi form dan draft SQLite
- File: `lib/features/customer/order/...`

**Verifikasi Mahasiswa:**
[Diisi setelah cek di HP & paham kodenya]
```

**Pembagian pengisian:**
- **Agen AI** hanya mengisi `Prompt Asli` dan `Tindakan Agen`. Agen **dilarang** mengisi `Verifikasi Mahasiswa`.
- **Mahasiswa** mengganti placeholder dengan: hasil uji di HP termasuk 1 kasus negatif; bagian kode yang diubah sendiri beserta alasannya; satu kalimat alur `UI → Provider → Repository → DB`.

**Aturan:**
- Prompt ditulis apa adanya. Bila memuat secret, ganti bagian itu dengan `[REDACTED]`.
- `Tindakan Agen` maksimal 4 baris.
- Dilarang menulis URL project, API key, token, atau password.
- Ketua memeriksa kelengkapan ai-log di setiap checkpoint.

---

## 6. Aturan Git & Kolaborasi

- Branch: `feat/<modul>-<nama>` atau `fix/<modul>-<nama>` (mis. `feat/customer-form-order`).
- Commit: `feat(T13): form order + validasi jadwal` — selalu mencantumkan ID task.
- **Dilarang** push langsung ke `main` dan dilarang `force push`.
- **Satu PR = satu fitur/screen.** Pembuat PR wajib menjelaskan satu fungsi dari PR-nya.
- Ketua me-review dan merge. Merge dilakukan pada **checkpoint tetap** (jadwal di `docs/RENCANA_KERJA.md`), bukan kapan saja, agar review tidak jadi bottleneck.
- Sebelum membuat PR: `git pull origin main`, selesaikan konflik, jalankan `flutter analyze`, lalu uji di HP.
- File inti bersama (`lib/models/`, `lib/core/`, `supabase/`, `pubspec.yaml`, `android/`) hanya diubah lewat PIC-nya (lihat `TASKS.md`). Anggota lain meminta perubahan lewat Ketua. **Pengecualian:** menambah satu baris route di `app_router.dart` dan satu Provider di `app.dart` untuk fitur milik sendiri, di dalam PR fitur itu.
- Setiap task selesai → update status di `docs/TASKS.md` + entri ai-log + commit.

---

## 7. Keamanan & Secret

- Kredensial Supabase hanya lewat `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- `service_role` key **tidak boleh** ada di aplikasi, repo, maupun chat dengan AI.
- `.gitignore` wajib memuat: `.env`, `*.keystore`, `key.properties`, `google-services.json`, `build/`, `.dart_tool/`.
- Semua tabel wajib RLS aktif; storage dokumen/foto bersifat private dengan signed URL.
- Sebelum setiap push: pastikan tidak ada secret di `git diff`.

---

## 8. Definition of Done (DoD)

Mengikuti `docs/ARCHITECTURE.md` bagian 15. Ringkasnya, sebuah task screen selesai jika:
berjalan di HP fisik, validasi aktif, loading/empty/error+retry tertangani, data bukan
hardcode, tanpa secret, ada 1 uji negatif, tampilan lolos font scale 1.3 + touch target ≥ 48 dp + refresh, status `TASKS.md` = DONE, dan ai-log terisi.

---

## 9. Batas Kewenangan Agen AI

Agen AI **boleh**: menulis kode di folder/file yang ditunjuk task, membuat uji, menjelaskan kode.

Agen AI **harus berhenti dan bertanya** bila diminta: mengubah skema/RLS/aturan bisnis,
menambah paket, mengubah file inti milik PIC lain, menyentuh secret, atau melakukan
sesuatu yang tidak ada di PRD (fitur di luar ruang lingkup, yaitu seluruh daftar `PRD.md` §4.2, antara lain FCM, chat, payment gateway,
antrean upload offline, logo watermark, dark mode).

---

## 10. Komunikasi Tim

- Standup singkat (maks. 10 menit) sebelum mulai kerja dan pada tiap checkpoint: apa selesai, apa lanjut, apa terblokir.
- Hambatan yang menahan anggota lain wajib dikabarkan **segera**, tidak menunggu checkpoint.
- Keputusan teknis baru dicatat di `ARCHITECTURE.md`/`PRD.md` (bagian Riwayat Perubahan) dan di-commit. Jangan diam-diam berbeda antar anggota.

---

## 11. Panduan Visual

**Semua warna, spacing, tipografi, radius, dan komponen reusable WAJIB mengikuti
`docs/DESIGN_SYSTEM.md`.** Dilarang hardcode nilai hex/spacing di widget; gunakan
token dari `lib/core/theme/` dan widget di `lib/core/widgets/`.