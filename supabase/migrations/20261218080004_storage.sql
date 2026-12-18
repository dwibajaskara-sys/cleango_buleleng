-- =====================================================================
-- CleanGo Buleleng - MIGRASI 4: STORAGE (bucket + policy)  (ARCHITECTURE §9, §6)
-- Jalankan SETELAH migrasi 3.
--
-- KONVENSI PATH (kolom *_url di tabel menyimpan PATH objek, bukan URL;
-- aplikasi membuat signed URL saat menampilkan):
--   mitra-docs      : <auth.uid()>/ktp.jpg , <auth.uid()>/diri.jpg
--   order-photos    : <auth.uid()>/<uuid-bebas>/lokasi.jpg | sebelum.jpg | sesudah.jpg
--   payment-proofs  : <auth.uid()>/<order_id>/bukti.jpg
--   avatars         : <auth.uid()>/avatar.jpg
-- Folder pertama WAJIB = id pengguna yang mengunggah.
-- =====================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('mitra-docs',     'mitra-docs',     false, 5242880, array['image/jpeg','image/png','image/webp']),
  ('order-photos',   'order-photos',   false, 5242880, array['image/jpeg','image/png','image/webp']),
  ('payment-proofs', 'payment-proofs', false, 5242880, array['image/jpeg','image/png','image/webp']),
  ('avatars',        'avatars',        true,  2097152, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- ---------- mitra-docs: pemilik tulis/baca, Admin baca ----------
create policy "mitra-docs insert owner" on storage.objects for insert to authenticated
  with check (bucket_id = 'mitra-docs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "mitra-docs update owner" on storage.objects for update to authenticated
  using (bucket_id = 'mitra-docs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "mitra-docs select owner or admin" on storage.objects for select to authenticated
  using (bucket_id = 'mitra-docs'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- ---------- order-photos: pengunggah tulis; baca = pengunggah, pihak order, Admin ----------
create policy "order-photos insert owner" on storage.objects for insert to authenticated
  with check (bucket_id = 'order-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "order-photos update owner" on storage.objects for update to authenticated
  using (bucket_id = 'order-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "order-photos select" on storage.objects for select to authenticated
  using (
    bucket_id = 'order-photos'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
      -- pelanggan pemilik order, atau mitra pemilik order (otomatis hanya setelah diambil:
      -- RLS orders baru mengizinkan mitra membaca setelah mitra_id terisi)
      or exists (select 1 from public.orders o
                  where o.foto_lokasi_url = storage.objects.name
                     or o.foto_sebelum_url = storage.objects.name
                     or o.foto_sesudah_url = storage.objects.name)
    )
  );

-- ---------- payment-proofs: pelanggan tulis; baca = pelanggan, mitra order tsb, Admin ----------
create policy "payment-proofs insert owner" on storage.objects for insert to authenticated
  with check (bucket_id = 'payment-proofs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "payment-proofs update owner" on storage.objects for update to authenticated
  using (bucket_id = 'payment-proofs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "payment-proofs select" on storage.objects for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
      or exists (select 1 from public.payments p where p.bukti_url = storage.objects.name)  -- RLS payments berlaku
    )
  );

-- ---------- avatars: baca publik, tulis pemilik ----------
create policy "avatars select public" on storage.objects for select to public
  using (bucket_id = 'avatars');
create policy "avatars insert owner" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatars update owner" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
