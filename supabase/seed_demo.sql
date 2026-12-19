-- Akun demo CleanGo Buleleng.
--
-- Pilihan yang disarankan: buat ketiga user melalui Supabase Dashboard >
-- Authentication > Users > Add user. Gunakan email demo di bawah, atur
-- password di Dashboard, dan pastikan email sudah dikonfirmasi. UUID Auth
-- dibuat oleh Supabase; skrip ini mencocokkan profil berdasarkan email.
-- Jangan simpan password atau service_role key di file ini.
-- Nilai demo login di aplikasi diatur terpisah pada dart_defines.json lokal.
--
-- Alternatif: pelanggan/mitra dapat dibuat melalui signUp dengan user metadata.
-- Trigger handle_new_user membuat profil otomatis; role mitra hanya diberikan
-- bila metadata role = 'mitra'. Admin tidak dapat dibuat melalui app signUp;
-- buat Admin secara manual. Skrip ini tetap perlu dijalankan untuk menetapkan
-- profil demo dan membuat dokumen mitra approved.
--
-- Jalankan skrip ini di Supabase SQL Editor setelah ketiga user Auth dibuat.
-- Path dokumen adalah placeholder; unggah file demo ke bucket mitra-docs jika
-- dokumen akan dibuka dari aplikasi.

BEGIN;

DO $$
DECLARE
  missing_emails text;
BEGIN
  SELECT string_agg(d.email, ', ')
  INTO missing_emails
  FROM (
    VALUES
      ('demo.pelanggan@example.com'),
      ('demo.mitra@example.com'),
      ('demo.admin@example.com')
  ) AS d(email)
  WHERE NOT EXISTS (
    SELECT 1
    FROM auth.users u
    WHERE lower(u.email) = lower(d.email)
  );

  IF missing_emails IS NOT NULL THEN
    RAISE EXCEPTION
      'Buat user Auth berikut terlebih dahulu melalui Dashboard: %',
      missing_emails;
  END IF;
END;
$$;

WITH demo_accounts AS (
  SELECT *
  FROM (
    VALUES
      (
        'demo.pelanggan@example.com',
        'pelanggan',
        'Demo Pelanggan',
        '0000000001',
        'Alamat demo pelanggan',
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        false
      ),
      (
        'demo.mitra@example.com',
        'mitra',
        'Demo Mitra',
        '0000000002',
        NULL::text,
        'Singaraja (demo)',
        'DEMO',
        '0000000000',
        'Demo Mitra',
        true
      ),
      (
        'demo.admin@example.com',
        'admin',
        'Demo Admin',
        '0000000003',
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        false
      )
  ) AS d(
    email,
    role,
    nama,
    no_hp,
    alamat_default,
    area_layanan,
    rekening_bank,
    rekening_no,
    rekening_nama,
    is_verified
  )
)
INSERT INTO public.profiles (
  id,
  role,
  nama,
  no_hp,
  email,
  alamat_default,
  is_verified,
  is_online,
  is_suspended,
  area_layanan,
  rekening_bank,
  rekening_no,
  rekening_nama
)
SELECT
  u.id,
  d.role,
  d.nama,
  d.no_hp,
  u.email,
  d.alamat_default,
  d.is_verified,
  false,
  false,
  d.area_layanan,
  d.rekening_bank,
  d.rekening_no,
  d.rekening_nama
FROM demo_accounts d
JOIN auth.users u ON lower(u.email) = lower(d.email)
ON CONFLICT DO NOTHING;

-- handle_new_user may already have created default profiles. SQL Editor runs
-- with a trusted database role, so update those rows to the intended demo role.
WITH demo_accounts AS (
  SELECT *
  FROM (
    VALUES
      (
        'demo.pelanggan@example.com',
        'pelanggan',
        'Demo Pelanggan',
        '0000000001',
        'Alamat demo pelanggan',
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        false
      ),
      (
        'demo.mitra@example.com',
        'mitra',
        'Demo Mitra',
        '0000000002',
        NULL::text,
        'Singaraja (demo)',
        'DEMO',
        '0000000000',
        'Demo Mitra',
        true
      ),
      (
        'demo.admin@example.com',
        'admin',
        'Demo Admin',
        '0000000003',
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        NULL::text,
        false
      )
  ) AS d(
    email,
    role,
    nama,
    no_hp,
    alamat_default,
    area_layanan,
    rekening_bank,
    rekening_no,
    rekening_nama,
    is_verified
  )
)
UPDATE public.profiles p
SET
  role = d.role,
  nama = d.nama,
  no_hp = d.no_hp,
  email = u.email,
  alamat_default = d.alamat_default,
  is_verified = d.is_verified,
  is_online = false,
  is_suspended = false,
  area_layanan = d.area_layanan,
  rekening_bank = d.rekening_bank,
  rekening_no = d.rekening_no,
  rekening_nama = d.rekening_nama
FROM demo_accounts d
JOIN auth.users u ON lower(u.email) = lower(d.email)
WHERE p.id = u.id;

INSERT INTO public.mitra_documents (
  id,
  mitra_id,
  foto_ktp_url,
  foto_diri_url,
  keahlian,
  status,
  catatan_admin
)
SELECT
  '00000000-0000-4000-8000-000000000001'::uuid,
  u.id,
  u.id::text || '/ktp.jpg',
  u.id::text || '/diri.jpg',
  'Layanan kebersihan rumah dan kost (demo)',
  'approved',
  NULL
FROM auth.users u
WHERE lower(u.email) = lower('demo.mitra@example.com')
ON CONFLICT DO NOTHING;

COMMIT;
