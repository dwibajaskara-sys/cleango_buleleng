-- =====================================================================
-- CleanGo Buleleng - SEED  (PRD v1.3 §7.3, ARCHITECTURE §5.12)
-- Jalankan SETELAH migrasi 1 (skema). Aman diulang (idempotent). Tanpa secret.
-- =====================================================================

insert into public.services (nama, deskripsi, tarif_dasar, satuan, aktif) values
 ('Bersih Kost',        'Pembersihan kamar kost: menyapu, mengepel, merapikan, membersihkan kamar mandi.', 60000,  'per_order', true),
 ('Bersih Rumah',       'Pembersihan rumah harian, tarif per jam kerja.',                                  40000,  'per_jam',  true),
 ('Cuci Jendela/Kaca',  'Pembersihan jendela dan kaca hingga bersih dan bebas noda.',                       50000,  'per_order', true),
 ('Deep Cleaning',      'Pembersihan menyeluruh sampai ke sudut dan noda membandel, tarif per m².',         5000,   'per_m2',   true),
 ('Cuci Sofa & Karpet', 'Cuci sofa dan karpet, termasuk penghilangan noda dan bau.',                        100000, 'per_order', true)
on conflict (nama) do nothing;

insert into public.service_addons (nama, harga, aktif) values
 ('Jendela',                15000, true),
 ('Kulkas',                 30000, true),
 ('Oven',                   25000, true),
 ('Kamar mandi tambahan',   20000, true)
on conflict (nama) do nothing;

insert into public.app_settings (key, value, keterangan) values
 ('titik_pusat_lat',            '-8.1167',  'Kampus Undiksha, Jl. Udayana No.11, Singaraja. VERIFIKASI di Google Maps (T03a)'),
 ('titik_pusat_lng',            '115.0908', 'Kampus Undiksha. VERIFIKASI di Google Maps (T03a)'),
 ('radius_max_km',              '10',       'Radius layanan maks. dari titik pusat'),
 ('gratis_km',                  '3',        'km pertama dari lokasi mitra yang bebas biaya'),
 ('tarif_per_km',               '2000',     'Rp per km setelah gratis_km'),
 ('biaya_jarak_maks',           '20000',    'Batas atas biaya jarak (Rp)'),
 ('batas_biaya_tambahan_persen','50',       'Maks. biaya tambahan, % dari estimasi_harga'),
 ('kedaluwarsa_menit',          '30',       'Order tanpa mitra kedaluwarsa setelah N menit'),
 ('jadwal_min_jam',             '2',        'Jadwal minimal N jam dari sekarang'),
 ('jadwal_maks_hari',           '7',        'Jadwal maksimal N hari ke depan'),
 ('persetujuan_biaya_menit',    '30',       'Batas waktu pelanggan menjawab biaya tambahan'),
 ('komplain_maks_hari',         '3',        'Komplain masih bisa diajukan N hari setelah selesai')
on conflict (key) do nothing;
