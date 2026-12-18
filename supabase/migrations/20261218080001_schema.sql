-- =====================================================================
-- CleanGo Buleleng - MIGRASI 1: SKEMA TABEL  (ARCHITECTURE v1.3 §5)
-- Jalankan PERTAMA di Supabase > SQL Editor. Aman dijalankan sekali saja.
-- =====================================================================

-- ---------- 5.1 profiles ----------
create table public.profiles (
  id               uuid primary key references auth.users(id) on delete cascade,
  role             text not null default 'pelanggan'
                     check (role in ('pelanggan','mitra','admin')),
  nama             text not null,
  no_hp            text,
  email            text,
  alamat_default   text,
  foto_profil_url  text,
  is_verified      boolean not null default false,   -- khusus mitra
  is_online        boolean not null default false,   -- khusus mitra
  is_suspended     boolean not null default false,   -- khusus mitra
  area_layanan     text,                             -- khusus mitra (kecamatan)
  rekening_bank    text,                             -- khusus mitra
  rekening_no      text,
  rekening_nama    text,
  rating_rata      numeric(3,2) not null default 0,  -- cache, diisi trigger
  created_at       timestamptz not null default now()
);

-- Helper peran (dipakai RLS). SECURITY DEFINER agar tidak rekursif pada RLS profiles.
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function public.is_mitra()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'mitra');
$$;

-- ---------- 5.2 mitra_documents ----------
create table public.mitra_documents (
  id             uuid primary key default gen_random_uuid(),
  mitra_id       uuid not null references public.profiles(id) on delete cascade,
  foto_ktp_url   text not null,      -- PATH objek di bucket mitra-docs
  foto_diri_url  text not null,
  keahlian       text,
  status         text not null default 'menunggu'
                   check (status in ('menunggu','approved','rejected')),
  catatan_admin  text,
  created_at     timestamptz not null default now(),
  constraint chk_rejected_wajib_alasan
    check (status <> 'rejected' or length(btrim(coalesce(catatan_admin,''))) > 0)
);
create index idx_mitra_docs_mitra on public.mitra_documents(mitra_id, created_at desc);

-- ---------- 5.3 services ----------
create table public.services (
  id          uuid primary key default gen_random_uuid(),
  nama        text not null unique,
  deskripsi   text,
  tarif_dasar numeric(12,0) not null check (tarif_dasar >= 0),
  satuan      text not null check (satuan in ('per_order','per_m2','per_jam')),
  aktif       boolean not null default true,
  created_at  timestamptz not null default now()
);

-- ---------- 5.4 service_addons ----------
create table public.service_addons (
  id     uuid primary key default gen_random_uuid(),
  nama   text not null unique,
  harga  numeric(12,0) not null check (harga >= 0),
  aktif  boolean not null default true
);

-- ---------- 5.12 app_settings ----------
create table public.app_settings (
  key        text primary key,
  value      text not null,
  keterangan text
);

-- Nomor urut kode order: CG-YYYY-NNNN
create sequence public.order_kode_seq start 1;

-- ---------- 5.5 orders ----------
create table public.orders (
  id                 uuid primary key default gen_random_uuid(),
  kode_order         text not null unique,
  pelanggan_id       uuid not null references public.profiles(id),
  mitra_id           uuid references public.profiles(id),
  service_id         uuid not null references public.services(id),
  alamat             text not null,
  kecamatan          text not null,
  lat                numeric(9,6) not null,
  lng                numeric(9,6) not null,
  jarak_pusat_km     numeric(8,3) not null,
  jarak_mitra_km     numeric(8,3),
  foto_lokasi_url    text not null,           -- PATH objek di bucket order-photos
  jadwal             timestamptz not null,
  catatan            text,
  faktor_satuan      numeric not null default 1 check (faktor_satuan > 0),
  estimasi_harga     numeric(12,0) not null check (estimasi_harga >= 0),
  biaya_jarak        numeric(12,0) not null default 0 check (biaya_jarak >= 0),
  harga_final        numeric(12,0) not null check (harga_final >= 0),
  biaya_tambahan     numeric(12,0) not null default 0 check (biaya_tambahan >= 0),
  alasan_biaya       text,
  biaya_diajukan_at  timestamptz,
  persetujuan_biaya  text not null default 'tidak_ada'
                       check (persetujuan_biaya in ('tidak_ada','menunggu','disetujui','ditolak')),
  status             text not null default 'menunggu_mitra'
                       check (status in ('menunggu_mitra','diambil_mitra','menuju_lokasi','dikerjakan',
                                         'menunggu_pembayaran','selesai',
                                         'dibatalkan_pelanggan','kedaluwarsa','dispute')),
  kedaluwarsa_at     timestamptz,
  mitra_lat          numeric(9,6),
  mitra_lng          numeric(9,6),
  mitra_snapshot_at  timestamptz,
  foto_sebelum_url   text,
  foto_sesudah_url   text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  -- Penjaga konsistensi anti double-order (lapis kedua selain update atomik)
  constraint chk_mitra_vs_status check (
    (status = 'menunggu_mitra' and mitra_id is null)
    or (status in ('diambil_mitra','menuju_lokasi','dikerjakan','menunggu_pembayaran','selesai') and mitra_id is not null)
    or status in ('dibatalkan_pelanggan','kedaluwarsa','dispute')
  )
);
create index idx_orders_pelanggan on public.orders(pelanggan_id, created_at desc);
create index idx_orders_mitra     on public.orders(mitra_id, created_at desc);
create index idx_orders_antrean   on public.orders(kedaluwarsa_at) where status = 'menunggu_mitra';

-- ---------- 5.6 order_addons ----------
create table public.order_addons (
  id        uuid primary key default gen_random_uuid(),
  order_id  uuid not null references public.orders(id) on delete cascade,
  addon_id  uuid not null references public.service_addons(id),
  nama      text not null,                -- salinan saat order dibuat
  harga     numeric(12,0) not null
);
create index idx_order_addons_order on public.order_addons(order_id);

-- ---------- 5.7 order_status_history ----------
create table public.order_status_history (
  id         uuid primary key default gen_random_uuid(),
  order_id   uuid not null references public.orders(id) on delete cascade,
  status     text not null,
  oleh       uuid references public.profiles(id),
  catatan    text,
  created_at timestamptz not null default now()
);
create index idx_osh_order on public.order_status_history(order_id, created_at);

-- ---------- 5.8 payments ----------
create table public.payments (
  id            uuid primary key default gen_random_uuid(),
  order_id      uuid not null references public.orders(id) on delete cascade,
  metode        text not null check (metode in ('cod','transfer')),
  nominal       numeric(12,0) not null,
  bukti_url     text,                      -- PATH objek di bucket payment-proofs
  status        text not null default 'menunggu_verifikasi'
                  check (status in ('menunggu_verifikasi','lunas','ditolak')),
  alasan_tolak  text,
  verified_by   uuid references public.profiles(id),
  created_at    timestamptz not null default now(),
  constraint chk_transfer_wajib_bukti check (metode = 'cod' or bukti_url is not null)
);
-- Satu pembayaran aktif per order (boleh upload ulang setelah ditolak)
create unique index uq_payment_aktif on public.payments(order_id)
  where status in ('menunggu_verifikasi','lunas');

-- ---------- 5.9 ratings ----------
create table public.ratings (
  id           uuid primary key default gen_random_uuid(),
  order_id     uuid not null unique references public.orders(id) on delete cascade,
  pelanggan_id uuid not null references public.profiles(id),
  mitra_id     uuid not null references public.profiles(id),
  bintang      int not null check (bintang between 1 and 5),
  ulasan       text,
  created_at   timestamptz not null default now()
);
create index idx_ratings_mitra on public.ratings(mitra_id);

-- ---------- 5.10 complaints ----------
create table public.complaints (
  id               uuid primary key default gen_random_uuid(),
  order_id         uuid not null references public.orders(id) on delete cascade,
  pelapor_id       uuid not null references public.profiles(id),
  isi              text not null,
  status           text not null default 'open' check (status in ('open','diproses','selesai')),
  tindakan_admin   text check (tindakan_admin in ('ditolak','peringatan_mitra','suspend_mitra','koreksi_harga','dispute')),
  tanggapan_admin  text,
  created_at       timestamptz not null default now()
);
create index idx_complaints_order on public.complaints(order_id);

-- ---------- 5.11 mitra_cancel_log ----------
create table public.mitra_cancel_log (
  id         uuid primary key default gen_random_uuid(),
  order_id   uuid not null references public.orders(id) on delete cascade,
  mitra_id   uuid not null references public.profiles(id),
  alasan     text not null check (length(btrim(alasan)) > 0),
  created_at timestamptz not null default now()
);

-- ---------- Aktifkan RLS di SEMUA tabel (policy ada di migrasi 3) ----------
alter table public.profiles             enable row level security;
alter table public.mitra_documents      enable row level security;
alter table public.services             enable row level security;
alter table public.service_addons       enable row level security;
alter table public.app_settings         enable row level security;
alter table public.orders               enable row level security;
alter table public.order_addons         enable row level security;
alter table public.order_status_history enable row level security;
alter table public.payments             enable row level security;
alter table public.ratings              enable row level security;
alter table public.complaints           enable row level security;
alter table public.mitra_cancel_log     enable row level security;
