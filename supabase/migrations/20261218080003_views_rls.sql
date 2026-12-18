-- =====================================================================
-- CleanGo Buleleng - MIGRASI 3: VIEW + RLS  (ARCHITECTURE §5.13, §6)
-- Jalankan SETELAH migrasi 2.
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. VIEW (berjalan sebagai pemilik view; pembatasan baris ada di WHERE)
-- ---------------------------------------------------------------------

-- orders_public: order menunggu_mitra TANPA alamat/lat/lng/no HP/foto.
-- Hanya terbaca mitra verified + online + tidak suspended.
create or replace view public.orders_public as
select o.id, o.kode_order, o.service_id, o.kecamatan, o.jarak_pusat_km,
       o.jadwal, o.estimasi_harga, o.status, o.kedaluwarsa_at
  from public.orders o
 where o.status = 'menunggu_mitra'
   and o.kedaluwarsa_at > now()
   and exists (select 1 from public.profiles p
                where p.id = auth.uid() and p.role = 'mitra'
                  and p.is_verified and p.is_online and not p.is_suspended);

-- mitra_public: profil publik mitra. Baris hanya untuk: diri sendiri, Admin,
-- atau mitra yang memegang order milik pemanggil. No HP & rekening ikut
-- tampil HANYA pada kasus terakhir (pelanggan butuh rekening untuk transfer).
create or replace view public.mitra_public as
select p.id, p.nama, p.foto_profil_url, p.rating_rata, p.area_layanan,
       case when held.ok then p.no_hp         end as no_hp,
       case when held.ok then p.rekening_bank end as rekening_bank,
       case when held.ok then p.rekening_no   end as rekening_no,
       case when held.ok then p.rekening_nama end as rekening_nama
  from public.profiles p
  cross join lateral (
    select exists (select 1 from public.orders o
                    where o.mitra_id = p.id and o.pelanggan_id = auth.uid()) as ok
  ) held
 where p.role = 'mitra'
   and (p.id = auth.uid() or public.is_admin() or held.ok);

-- TAMBAHAN (di luar daftar ARCH): kontak pelanggan untuk mitra pemilik order
-- aktif. Dibutuhkan agar "no HP terbuka setelah diambil" benar-benar bisa
-- dibaca mitra, karena mitra tidak boleh membaca tabel profiles orang lain.
create or replace view public.pelanggan_kontak as
select o.id as order_id, p.id as pelanggan_id, p.nama, p.no_hp
  from public.orders o
  join public.profiles p on p.id = o.pelanggan_id
 where o.mitra_id = auth.uid()
   and o.status in ('diambil_mitra','menuju_lokasi','dikerjakan','menunggu_pembayaran');

revoke all on public.orders_public, public.mitra_public, public.pelanggan_kontak from public, anon;
grant select on public.orders_public, public.mitra_public, public.pelanggan_kontak to authenticated;

-- ---------------------------------------------------------------------
-- B. HAK AKSES TABEL (lapis pertama sebelum RLS)
-- ---------------------------------------------------------------------
revoke all on all tables in schema public from anon;

-- Tabel yang tidak boleh ditulis langsung dari klien (hanya lewat RPC/trigger)
revoke insert, update, delete on public.orders               from authenticated;
revoke insert, update, delete on public.order_addons         from authenticated;
revoke insert, update, delete on public.order_status_history from authenticated;
revoke insert, update, delete on public.mitra_cancel_log     from authenticated;
revoke insert, update, delete on public.complaints           from authenticated;
revoke insert, update, delete on public.app_settings         from authenticated;
revoke delete                 on public.profiles             from authenticated;
revoke insert                 on public.profiles             from authenticated;  -- hanya trigger handle_new_user
revoke update, delete         on public.payments             from authenticated;  -- konfirmasi lewat RPC
revoke update, delete         on public.ratings              from authenticated;  -- rating tidak bisa diubah
revoke update, delete         on public.mitra_documents      from authenticated;  -- update khusus Admin (policy)
grant  update                 on public.mitra_documents      to authenticated;    -- dibatasi policy: hanya Admin

-- ---------------------------------------------------------------------
-- C. POLICY RLS
-- ---------------------------------------------------------------------

-- profiles
create policy profiles_select_own   on public.profiles for select to authenticated
  using (id = auth.uid());
create policy profiles_select_admin on public.profiles for select to authenticated
  using (public.is_admin());
create policy profiles_update_own   on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());     -- kolom sensitif dijaga trigger guard
create policy profiles_update_admin on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- mitra_documents
create policy docs_insert_own on public.mitra_documents for insert to authenticated
  with check (
    mitra_id = auth.uid() and public.is_mitra() and status = 'menunggu'
    and not exists (select 1 from public.mitra_documents d
                     where d.mitra_id = auth.uid() and d.status in ('menunggu','approved'))
  );
create policy docs_select_own   on public.mitra_documents for select to authenticated
  using (mitra_id = auth.uid());
create policy docs_select_admin on public.mitra_documents for select to authenticated
  using (public.is_admin());
create policy docs_update_admin on public.mitra_documents for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- services
create policy services_select on public.services for select to authenticated
  using (
    aktif or public.is_admin()
    or exists (select 1 from public.orders o
                where o.service_id = services.id
                  and (o.pelanggan_id = auth.uid() or o.mitra_id = auth.uid()))   -- riwayat layanan nonaktif
  );
create policy services_admin_ins on public.services for insert to authenticated with check (public.is_admin());
create policy services_admin_upd on public.services for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy services_admin_del on public.services for delete to authenticated using (public.is_admin());

-- service_addons
create policy addons_select on public.service_addons for select to authenticated
  using (aktif or public.is_admin());
create policy addons_admin_ins on public.service_addons for insert to authenticated with check (public.is_admin());
create policy addons_admin_upd on public.service_addons for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy addons_admin_del on public.service_addons for delete to authenticated using (public.is_admin());

-- app_settings (baca saja; ubah lewat SQL Editor/dashboard)
create policy settings_select on public.app_settings for select to authenticated using (true);

-- orders: baca saja. Mitra TIDAK bisa membaca order sebelum mengambil (pakai orders_public)
create policy orders_select on public.orders for select to authenticated
  using (pelanggan_id = auth.uid() or mitra_id = auth.uid() or public.is_admin());

-- Tabel turunan: terbaca bila order induknya terbaca (RLS orders ikut berlaku di subquery)
create policy order_addons_select on public.order_addons for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_addons.order_id));
create policy osh_select on public.order_status_history for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_status_history.order_id));

-- payments: pelanggan insert (nominal/status dipaksa trigger); baca via order induk
create policy payments_insert on public.payments for insert to authenticated
  with check (
    status = 'menunggu_verifikasi'
    and exists (select 1 from public.orders o where o.id = payments.order_id and o.pelanggan_id = auth.uid())
  );
create policy payments_select on public.payments for select to authenticated
  using (exists (select 1 from public.orders o where o.id = payments.order_id));

-- ratings
create policy ratings_insert on public.ratings for insert to authenticated
  with check (
    pelanggan_id = auth.uid()
    and exists (select 1 from public.orders o
                 where o.id = ratings.order_id and o.pelanggan_id = auth.uid() and o.status = 'selesai')
  );
create policy ratings_select on public.ratings for select to authenticated
  using (pelanggan_id = auth.uid() or mitra_id = auth.uid() or public.is_admin());

-- complaints (tulis lewat RPC)
create policy complaints_select on public.complaints for select to authenticated
  using (
    pelapor_id = auth.uid() or public.is_admin()
    or exists (select 1 from public.orders o where o.id = complaints.order_id and o.mitra_id = auth.uid())
  );

-- mitra_cancel_log
create policy cancel_select on public.mitra_cancel_log for select to authenticated
  using (mitra_id = auth.uid() or public.is_admin());
