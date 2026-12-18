# AGENTS.md — Aturan Kerja Agen AI
## CleanGo Buleleng — Aplikasi Pemesanan Cleaning Service On-Demand Terverifikasi

> Versi 1.2 — 17 Desember 2026 (sinkron dengan PRD v1.3, ARCHITECTURE v1.3, TASKS v1.1, RENCANA_KERJA v1.1)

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
- Mengubah file di luar tanggung jawab sendiri (lihat `TASKS.md` §5), terutama `models/`, `core/`, `supabase/`, `pubspec.yaml`.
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

Prinsip utama: **satu file = satu pemilik** (`TASKS.md` §5). Konflik dicegah lewat pembagian
folder, bukan diselesaikan belakangan. Setiap orang hanya mengubah dan meng-commit
file miliknya sendiri.

### 6.1 Branch

- Format: `feat/<modul>-<nama>` atau `fix/<modul>-<nama>` (mis. `feat/customer-form-order`).
- Selalu dibuat dari `main` terbaru. Satu branch = satu task/screen.
- Branch `feat/core-foundation` (titik kontrak **K1**, Kamis 10.30) berisi tema, widget, model, route, dan placeholder.
  Semua anggota **menggabungkannya** ke branch kerja masing-masing (`git merge`) agar bisa menjalankan aplikasi dan menguji screen sendiri.
- **Dilarang** push langsung ke `main` dan dilarang `force push` (termasuk `--force-with-lease` pada branch bersama).
  Perbaikan darurat langsung ke `main` hanya dengan izin Ketua.

### 6.2 Commit

**Format pesan:** `<tipe>(<ID task>): <ringkasan singkat>`, selalu mencantumkan ID task.

| Tipe | Dipakai untuk | Contoh |
|---|---|---|
| `feat` | fitur/screen baru | `feat(T13): form order + validasi jadwal` |
| `fix` | perbaikan bug | `fix(T22): pesan saat order sudah diambil mitra lain` |
| `refactor` | merapikan tanpa mengubah perilaku | `refactor(T18): pisah cache dao` |
| `test` | uji | `test(T13): kasus jadwal kurang dari 2 jam` |
| `docs` | dokumen, status task, ai-log | `docs(T13): status REVIEW + ai-log` |
| `chore` | konfigurasi, dependensi | `chore(T01): izin kamera & lokasi` |

**Aturan commit:**
1. **Commit hanya file milik sendiri.** Tambahkan file secara eksplisit:
   ```bash
   git add lib/features/customer/order/ lib/core/local_db/draft_dao.dart
   ```
   **Dilarang** `git add .`, `git add -A`, dan `git commit -a`, karena ikut membawa perubahan yang tidak disengaja
   (file orang lain, `main.dart`, konfigurasi lokal).
2. **Cek sebelum commit:** `git status` lalu `git diff --staged`. Pastikan hanya file yang dimaksud, dan **tidak ada secret** (§7).
3. **Commit kecil dan sering** (satu perubahan logis per commit), jangan menumpuk seharian lalu satu commit besar.
4. **`main.dart` tidak diubah** oleh anggota (milik Ketua). Route dan Provider disambungkan lewat §6.3, bukan dengan mengubah `main.dart`.
5. **Perubahan sementara untuk uji lokal** (mis. memaksa membuka screen tertentu, data tiruan) **tidak boleh ikut ter-commit**.
   Simpan dengan `git stash`, atau kembalikan sebelum `git add`. Jangan membiarkannya menggantung di working tree.
6. **Status task dan ai-log** (`TASKS.md`, `docs/ai-log/<NIM>.md`) di-commit **terpisah** dari kode, dengan tipe `docs`.

### 6.3 File Bersama (Satu-satunya Titik yang Diedit Banyak Orang)

| File | Pemilik | Yang boleh dilakukan anggota lain | Di mana |
|---|---|---|---|
| `lib/core/router/app_router.dart` | Ketua | Mengganti placeholder dengan screen milik sendiri. **Satu baris route** per fitur | Di dalam PR fitur itu |
| `lib/app.dart` | Ketua | Menambah **satu Provider** di `MultiProvider` untuk fitur sendiri | Di dalam PR fitur itu |
| `docs/TASKS.md` | Ketua | Mengubah **hanya baris task sendiri** (kolom Status/PIC). Jangan memformat ulang tabel | Commit `docs` terpisah |
| `lib/main.dart`, `lib/models/`, `lib/core/` lainnya, `pubspec.yaml`, `android/`, `supabase/` | Ketua | **Tidak boleh diubah.** Minta lewat Ketua | — |

**Cara menekan konflik di file bersama:**
- Ketua menyiapkan blok bertanda per anggota di `app_router.dart` dan `app.dart` saat K1
  (mis. `// --- Pelanggan (Syaeful) ---`, `// --- Mitra & Admin (Rona) ---`). Tiap anggota hanya menyentuh blok sendiri.
- Jangan mengurutkan ulang, memformat ulang, atau merapikan isi file bersama.
- Pengecualian sementara untuk task limpahan: lihat `TASKS.md` §6.

### 6.4 Pull Request dan Merge

- **Satu PR = satu fitur/screen.** Pembuat PR wajib menjelaskan satu fungsi dari PR-nya.
- Sebelum membuka PR:
  1. `git pull origin main` (atau `git merge origin/main`) ke branch kerja,
  2. selesaikan konflik sendiri (§6.5),
  3. jalankan `flutter analyze` sampai bersih,
  4. uji di HP fisik, termasuk 1 kasus negatif.
- Ketua me-review dan merge **hanya pada checkpoint tetap** (jadwal di `docs/RENCANA_KERJA.md`), bukan kapan saja, agar review tidak jadi bottleneck.
- Merge di luar checkpoint hanya untuk perbaikan darurat atas izin Ketua.
- **Rutin sinkron:** `git pull origin main` setiap selesai satu task dan pagi hari sebelum mulai kerja, jangan menunggu menjelang PR.

### 6.5 Penyelesaian Konflik

Pembuat PR yang menanggung dan menyelesaikan konflik di branch-nya, bukan Ketua.

1. Jalankan `git pull origin main`. Buka file yang bertanda konflik.
2. Untuk `app_router.dart` dan `app.dart`, konflik hampir selalu berupa dua baris yang sama-sama ditambahkan.
   **Pertahankan kedua baris**, hapus penanda `<<<<<<<`, `=======`, `>>>>>>>`.
3. Untuk `TASKS.md`, pertahankan perubahan baris milik orang lain dan baris milik sendiri.
4. Jangan menimpa file dengan versi sendiri secara penuh (`--ours` / `--theirs` pada seluruh file) tanpa memeriksa isinya.
5. Jalankan `flutter analyze` dan jalankan aplikasi. Baru commit hasil penggabungan: `chore(Txx): merge main`.
6. Bila ragu atau konflik menyentuh file milik orang lain, **hentikan dan tanyakan** ke pemilik file atau Ketua.

### 6.6 Task Limpahan

Bila task dilimpahkan ke Ketua (`TASKS.md` §6): ubah kolom PIC (`Rona → Kara`), pemilik asal **berhenti menyentuh** folder task itu,
dan ai-log ditulis di file milik pelaksana. Hal ini mencegah dua orang mengedit file yang sama.

### 6.7 Penutup Task

Setiap task selesai → update status di `docs/TASKS.md` (baris sendiri) + entri ai-log + commit `docs`.

---

## 7. Keamanan & Secret

- Kredensial Supabase hanya lewat `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- `service_role` key **tidak boleh** ada di aplikasi, repo, maupun chat dengan AI.
- `.gitignore` wajib memuat: `.env`, `*.keystore`, `key.properties`, `google-services.json`, `build/`, `.dart_tool/`.
- Semua tabel wajib RLS aktif; storage dokumen/foto bersifat private dengan signed URL.
- Sebelum setiap commit dan push: pastikan tidak ada secret di `git diff --staged`.
- Bila secret terlanjur ter-commit, **segera beri tahu Ketua** agar kunci diganti. Menghapus commit saja tidak cukup karena riwayatnya tetap ada.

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

Agen AI **dilarang** menjalankan `git add .`, `git add -A`, `git commit -a`, `git push --force`, atau push ke `main`.
Agen hanya menyarankan perintah Git; mahasiswa yang menjalankannya setelah memeriksa `git status` dan `git diff --staged`.

---

## 10. Komunikasi Tim

- Standup singkat (maks. 10 menit) sebelum mulai kerja dan pada tiap checkpoint: apa selesai, apa lanjut, apa terblokir.
- Hambatan yang menahan anggota lain wajib dikabarkan **segera**, tidak menunggu checkpoint.
- Bila akan mengubah file yang sama dengan anggota lain (kasus langka), **kabari dulu** di grup agar tidak bersamaan.
- Keputusan teknis baru dicatat di `ARCHITECTURE.md`/`PRD.md` (bagian Riwayat Perubahan) dan di-commit. Jangan diam-diam berbeda antar anggota.

---

## 11. Panduan Visual

**Semua warna, spacing, tipografi, radius, dan komponen reusable WAJIB mengikuti
`docs/DESIGN_SYSTEM.md`.** Dilarang hardcode nilai hex/spacing di widget; gunakan
token dari `lib/core/theme/` dan widget di `lib/core/widgets/`.

---

## 12. Riwayat Perubahan

| Versi | Tanggal | Perubahan | Oleh |
|---|---|---|---|
| 1.1 | 17 Des 2026 | Sinkron PRD v1.3 dan ARCHITECTURE v1.3 | Tim |
| 1.2 | 17 Des 2026 | §6 diperinci: format dan tipe commit, `git add` eksplisit (larangan `git add .`/`-A`/`-a`), `main.dart` tidak diubah, perubahan lokal sementara tidak di-commit, tabel file bersama, blok bertanda per anggota di `app_router.dart` dan `app.dart`, prosedur penyelesaian konflik, aturan task limpahan; §7 penanganan secret yang terlanjur ter-commit; §9 larangan perintah Git berisiko bagi agen; §10 kabar bila menyentuh file yang sama | Tim |
