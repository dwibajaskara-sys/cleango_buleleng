-- =====================================================================
-- CleanGo Buleleng - MIGRASI 2: FUNGSI, TRIGGER, RPC  (ARCHITECTURE §5.13-5.14, §7, §8)
-- Jalankan SETELAH migrasi 1 dan seed.
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. Helper
-- ---------------------------------------------------------------------
create or replace function public.app_setting_num(p_key text)
returns numeric language plpgsql stable security definer set search_path = public as $$
declare v numeric;
begin
  select value::numeric into v from public.app_settings where key = p_key;
  if v is null then raise exception 'Pengaturan "%" belum diisi', p_key; end if;
  return v;
end $$;

-- Jarak garis lurus (haversine), km. Tanpa PostGIS.
create or replace function public.haversine_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric)
returns numeric language sql immutable as $$
  select (2 * 6371 * asin(least(1, sqrt(
      power(sin(radians((lat2 - lat1)::float8) / 2), 2)
    + cos(radians(lat1::float8)) * cos(radians(lat2::float8))
      * power(sin(radians((lng2 - lng1)::float8) / 2), 2)
  ))))::numeric;
$$;

-- biaya_jarak = min(maks, max(0, ceil(jarak) - gratis_km) * tarif_per_km)   (ARCH §8)
create or replace function public.hitung_biaya_jarak(p_jarak_km numeric)
returns numeric language sql stable security definer set search_path = public as $$
  select least(public.app_setting_num('biaya_jarak_maks'),
               greatest(0, ceil(p_jarak_km) - public.app_setting_num('gratis_km'))
               * public.app_setting_num('tarif_per_km'));
$$;

-- ---------------------------------------------------------------------
-- B. Trigger
-- ---------------------------------------------------------------------

-- B1. updated_at
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

create trigger trg_orders_updated_at before update on public.orders
  for each row execute function public.set_updated_at();

-- B2. handle_new_user: baris profiles otomatis saat akun Auth dibuat.
--     role DIPAKSA pelanggan/mitra (admin hanya dibuat manual), flag verifikasi = false.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  m jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  v_role := case when m->>'role' = 'mitra' then 'mitra' else 'pelanggan' end;
  insert into public.profiles (id, role, nama, no_hp, email, area_layanan,
                               rekening_bank, rekening_no, rekening_nama,
                               is_verified, is_online, is_suspended)
  values (new.id, v_role,
          coalesce(nullif(btrim(m->>'nama'), ''), split_part(coalesce(new.email,'pengguna'), '@', 1)),
          nullif(btrim(m->>'no_hp'), ''), new.email,
          case when v_role = 'mitra' then nullif(btrim(m->>'area_layanan'), '') end,
          case when v_role = 'mitra' then nullif(btrim(m->>'rekening_bank'), '') end,
          case when v_role = 'mitra' then nullif(btrim(m->>'rekening_no'), '') end,
          case when v_role = 'mitra' then nullif(btrim(m->>'rekening_nama'), '') end,
          false, false, false);
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- B3. Pengguna biasa tidak boleh mengubah role / is_verified / is_suspended / rating_rata.
--     (SECURITY INVOKER: current_user = peran pemanggil. Dashboard SQL / fungsi definer = postgres => lolos.)
create or replace function public.guard_profiles_update()
returns trigger language plpgsql as $$
begin
  if current_user in ('authenticated','anon') and not public.is_admin() then
    new.id           := old.id;
    new.role         := old.role;
    new.is_verified  := old.is_verified;
    new.is_suspended := old.is_suspended;
    new.rating_rata  := old.rating_rata;
  end if;
  return new;
end $$;

create trigger trg_profiles_guard before update on public.profiles
  for each row execute function public.guard_profiles_update();

-- B4. Dokumen mitra approved/rejected -> sinkron profiles.is_verified (hanya dokumen terbaru)
create or replace function public.sync_mitra_verified()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.mitra_documents d
             where d.mitra_id = new.mitra_id and d.created_at > new.created_at) then
    return new;  -- bukan dokumen terbaru
  end if;
  if new.status = 'approved' then
    update public.profiles set is_verified = true  where id = new.mitra_id;
  elsif new.status = 'rejected' then
    update public.profiles set is_verified = false, is_online = false where id = new.mitra_id;
  end if;
  return new;
end $$;

create trigger trg_docs_sync after update of status on public.mitra_documents
  for each row execute function public.sync_mitra_verified();

-- B5. Validasi transisi status order (matriks ARCH §7)
create or replace function public.order_guard_transition()
returns trigger language plpgsql as $$
declare ok boolean;
begin
  ok := case old.status
    when 'menunggu_mitra'      then new.status in ('diambil_mitra','dibatalkan_pelanggan','kedaluwarsa')
    when 'diambil_mitra'       then new.status in ('menuju_lokasi','menunggu_mitra','dispute')
    when 'menuju_lokasi'       then new.status in ('dikerjakan','menunggu_mitra','dispute')
    when 'dikerjakan'          then new.status in ('menunggu_pembayaran','dispute')
    when 'menunggu_pembayaran' then new.status in ('selesai','dispute')
    when 'selesai'             then new.status in ('dispute')
    else false
  end;
  if not ok then
    raise exception 'Transisi status tidak diizinkan: % -> %', old.status, new.status;
  end if;
  return new;
end $$;

create trigger trg_orders_guard before update of status on public.orders
  for each row when (old.status is distinct from new.status)
  execute function public.order_guard_transition();

-- B6. Catat order_status_history. Catatan dikirim RPC lewat set_config('app.catatan', ..., true)
create or replace function public.order_log_status()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into public.order_status_history (order_id, status, oleh, catatan)
    values (new.id, new.status, new.pelanggan_id, 'Order dibuat');
  else
    insert into public.order_status_history (order_id, status, oleh, catatan)
    values (new.id, new.status, auth.uid(), nullif(current_setting('app.catatan', true), ''));
  end if;
  return new;
end $$;

create trigger trg_orders_log_ins after insert on public.orders
  for each row execute function public.order_log_status();
create trigger trg_orders_log_upd after update of status on public.orders
  for each row when (old.status is distinct from new.status)
  execute function public.order_log_status();

-- B7. payments: nominal = harga_final dipaksa server; hanya pemilik order saat menunggu_pembayaran
create or replace function public.payments_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare o public.orders;
begin
  select * into o from public.orders where id = new.order_id;
  if not found or o.pelanggan_id is distinct from auth.uid() then
    raise exception 'Order tidak ditemukan';
  end if;
  if o.status <> 'menunggu_pembayaran' then
    raise exception 'Pembayaran hanya bisa dibuat saat status menunggu_pembayaran';
  end if;
  new.nominal      := o.harga_final;
  new.status       := 'menunggu_verifikasi';
  new.verified_by  := null;
  new.alasan_tolak := null;
  return new;
end $$;

create trigger trg_payments_ins before insert on public.payments
  for each row execute function public.payments_before_insert();

-- B8. ratings: hanya setelah selesai, mitra diambil dari order
create or replace function public.ratings_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare o public.orders;
begin
  select * into o from public.orders where id = new.order_id;
  if not found or o.pelanggan_id is distinct from auth.uid() then
    raise exception 'Order tidak ditemukan';
  end if;
  if o.status <> 'selesai' then
    raise exception 'Rating hanya bisa diberikan setelah order selesai';
  end if;
  new.pelanggan_id := o.pelanggan_id;
  new.mitra_id     := o.mitra_id;
  return new;
end $$;

create trigger trg_ratings_ins before insert on public.ratings
  for each row execute function public.ratings_before_insert();

create or replace function public.ratings_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.profiles
     set rating_rata = (select round(avg(bintang)::numeric, 2) from public.ratings where mitra_id = new.mitra_id)
   where id = new.mitra_id;
  return new;
end $$;

create trigger trg_ratings_avg after insert on public.ratings
  for each row execute function public.ratings_after_insert();

-- ---------------------------------------------------------------------
-- C. RPC (ARCH §5.14). Semua perubahan status order HANYA lewat sini.
-- ---------------------------------------------------------------------

-- C1. server_time
create or replace function public.server_time()
returns timestamptz language sql stable as $$ select now(); $$;

-- C2. expire_stale_orders
create or replace function public.expire_stale_orders()
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;

  perform set_config('app.catatan', 'Kedaluwarsa: tidak ada mitra yang mengambil', true);
  update public.orders set status = 'kedaluwarsa'
   where status = 'menunggu_mitra' and kedaluwarsa_at < now();
  perform set_config('app.catatan', '', true);

  update public.orders
     set persetujuan_biaya = 'ditolak', biaya_tambahan = 0
   where persetujuan_biaya = 'menunggu'
     and biaya_diajukan_at + make_interval(mins => public.app_setting_num('persetujuan_biaya_menit')::int) < now();
end $$;

-- C3. buat_order
create or replace function public.buat_order(
  p_service_id uuid, p_alamat text, p_kecamatan text, p_lat numeric, p_lng numeric,
  p_foto_lokasi_url text, p_jadwal timestamptz, p_catatan text,
  p_faktor_satuan numeric, p_addon_ids uuid[] default '{}')
returns public.orders language plpgsql security definer set search_path = public as $$
declare
  v_svc    public.services;
  v_jarak  numeric;
  v_addon_total numeric := 0;
  v_addon_n int;
  v_ids    uuid[];
  v_est    numeric;
  v_kode   text;
  v_exp    timestamptz;
  v_order  public.orders;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  if not exists (select 1 from public.profiles where id = auth.uid() and role = 'pelanggan') then
    raise exception 'Hanya pelanggan yang dapat membuat order';
  end if;

  select * into v_svc from public.services where id = p_service_id and aktif;
  if not found then raise exception 'Layanan tidak tersedia'; end if;

  if p_alamat is null or length(btrim(p_alamat)) not between 10 and 200 then
    raise exception 'Alamat harus 10-200 karakter';
  end if;
  if p_kecamatan is null or length(btrim(p_kecamatan)) = 0 then
    raise exception 'Kecamatan wajib diisi';
  end if;
  if p_lat is null or p_lng is null or p_lat not between -90 and 90 or p_lng not between -180 and 180 then
    raise exception 'Pin lokasi tidak valid';
  end if;
  if p_foto_lokasi_url is null or length(btrim(p_foto_lokasi_url)) = 0 then
    raise exception 'Foto lokasi wajib diunggah';
  end if;
  if p_catatan is not null and length(p_catatan) > 200 then
    raise exception 'Catatan maksimal 200 karakter';
  end if;

  -- faktor_satuan sesuai satuan
  if v_svc.satuan = 'per_order' then
    p_faktor_satuan := 1;
  elsif v_svc.satuan = 'per_m2' then
    if p_faktor_satuan is null or p_faktor_satuan <> trunc(p_faktor_satuan) or p_faktor_satuan not between 1 and 500 then
      raise exception 'Luas harus bilangan bulat 1-500 m2';
    end if;
  else
    if p_faktor_satuan is null or p_faktor_satuan <> trunc(p_faktor_satuan) or p_faktor_satuan not between 1 and 8 then
      raise exception 'Durasi harus bilangan bulat 1-8 jam';
    end if;
  end if;

  -- jadwal: min now+2 jam, maks now+7 hari (toleransi 1 menit utk selisih jam HP)
  if p_jadwal is null
     or p_jadwal < now() + make_interval(mins => (public.app_setting_num('jadwal_min_jam') * 60)::int - 1)
     or p_jadwal > now() + make_interval(days => public.app_setting_num('jadwal_maks_hari')::int) then
    raise exception 'Jadwal harus antara % jam dan % hari dari sekarang',
      public.app_setting_num('jadwal_min_jam')::int, public.app_setting_num('jadwal_maks_hari')::int;
  end if;

  -- radius
  v_jarak := public.haversine_km(p_lat, p_lng,
               public.app_setting_num('titik_pusat_lat'), public.app_setting_num('titik_pusat_lng'));
  if v_jarak > public.app_setting_num('radius_max_km') then
    raise exception 'Lokasi di luar jangkauan layanan (maks. % km dari Kampus Undiksha Singaraja)',
      public.app_setting_num('radius_max_km')::int;
  end if;

  -- add-on (unik, semua harus aktif)
  select coalesce(array_agg(distinct x), '{}') into v_ids from unnest(coalesce(p_addon_ids,'{}')) x;
  select count(*), coalesce(sum(harga),0) into v_addon_n, v_addon_total
    from public.service_addons where id = any(v_ids) and aktif;
  if v_addon_n <> coalesce(array_length(v_ids,1),0) then
    raise exception 'Ada add-on yang tidak tersedia';
  end if;

  v_est  := v_svc.tarif_dasar * p_faktor_satuan + v_addon_total;
  v_kode := 'CG-' || to_char(now() at time zone 'Asia/Makassar', 'YYYY') || '-'
            || lpad(nextval('public.order_kode_seq')::text, 4, '0');
  v_exp  := least(now() + make_interval(mins => public.app_setting_num('kedaluwarsa_menit')::int),
                  p_jadwal - interval '1 hour');

  insert into public.orders (kode_order, pelanggan_id, service_id, alamat, kecamatan, lat, lng,
        jarak_pusat_km, foto_lokasi_url, jadwal, catatan, faktor_satuan,
        estimasi_harga, harga_final, status, kedaluwarsa_at)
  values (v_kode, auth.uid(), p_service_id, btrim(p_alamat), btrim(p_kecamatan), p_lat, p_lng,
        round(v_jarak, 3), p_foto_lokasi_url, p_jadwal, nullif(btrim(coalesce(p_catatan,'')),''), p_faktor_satuan,
        v_est, v_est, 'menunggu_mitra', v_exp)
  returning * into v_order;

  insert into public.order_addons (order_id, addon_id, nama, harga)
  select v_order.id, a.id, a.nama, a.harga from public.service_addons a where a.id = any(v_ids);

  return v_order;
end $$;

-- C4. batalkan_order_pelanggan
create or replace function public.batalkan_order_pelanggan(p_order_id uuid)
returns public.orders language plpgsql security definer set search_path = public as $$
declare v public.orders;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  perform set_config('app.catatan', 'Dibatalkan pelanggan', true);
  update public.orders set status = 'dibatalkan_pelanggan'
   where id = p_order_id and pelanggan_id = auth.uid() and status = 'menunggu_mitra'
  returning * into v;
  if not found then
    raise exception 'Order tidak bisa dibatalkan (sudah diambil mitra atau tidak ditemukan)';
  end if;
  return v;
end $$;

-- C5. ambil_order  (ATOMIK; hasil KOSONG bila sudah diambil mitra lain)
create or replace function public.ambil_order(p_order_id uuid, p_lat numeric, p_lng numeric)
returns setof public.orders language plpgsql security definer set search_path = public as $$
declare
  p public.profiles;
  o public.orders;
  v_jarak numeric;
  v_biaya numeric;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  select * into p from public.profiles where id = auth.uid();
  if not found or p.role <> 'mitra' then raise exception 'Hanya mitra yang dapat mengambil order'; end if;
  if p.is_suspended then raise exception 'Akun Anda ditangguhkan'; end if;
  if not p.is_verified then raise exception 'Akun Anda belum terverifikasi'; end if;
  if not p.is_online then raise exception 'Aktifkan status Online terlebih dahulu'; end if;
  if p_lat is null or p_lng is null or p_lat not between -90 and 90 or p_lng not between -180 and 180 then
    raise exception 'Lokasi (GPS) Anda diperlukan untuk mengambil order';
  end if;

  select * into o from public.orders where id = p_order_id and status = 'menunggu_mitra' and mitra_id is null;
  if not found then return; end if;                       -- sudah diambil / tidak ada

  v_jarak := public.haversine_km(o.lat, o.lng, p_lat, p_lng);
  v_biaya := public.hitung_biaya_jarak(v_jarak);

  perform set_config('app.catatan', 'Order diambil mitra', true);
  return query
    with u as (
      update public.orders
         set mitra_id = auth.uid(), status = 'diambil_mitra',
             mitra_lat = p_lat, mitra_lng = p_lng, mitra_snapshot_at = now(),
             jarak_mitra_km = round(v_jarak, 3),
             biaya_jarak = v_biaya,
             harga_final = estimasi_harga + v_biaya
       where id = p_order_id and status = 'menunggu_mitra' and mitra_id is null
         and kedaluwarsa_at > now()
      returning *)
    select * from u;
end $$;

-- C6. simpan_foto_kerja  (TAMBAHAN di luar kontrak §5.14: klien tidak boleh UPDATE orders,
--     jadi simpan path foto sebelum/sesudah lewat RPC ini. Catat di ARCHITECTURE.)
create or replace function public.simpan_foto_kerja(p_order_id uuid, p_jenis text, p_path text)
returns public.orders language plpgsql security definer set search_path = public as $$
declare v public.orders;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  if p_path is null or length(btrim(p_path)) = 0 then raise exception 'Path foto kosong'; end if;
  if p_jenis = 'sebelum' then
    update public.orders set foto_sebelum_url = p_path
     where id = p_order_id and mitra_id = auth.uid() and status in ('menuju_lokasi','dikerjakan')
    returning * into v;
  elsif p_jenis = 'sesudah' then
    update public.orders set foto_sesudah_url = p_path
     where id = p_order_id and mitra_id = auth.uid() and status = 'dikerjakan'
    returning * into v;
  else
    raise exception 'Jenis foto harus sebelum atau sesudah';
  end if;
  if not found then raise exception 'Foto tidak bisa disimpan pada status order saat ini'; end if;
  return v;
end $$;

-- C7. ubah_status_order
create or replace function public.ubah_status_order(
  p_order_id uuid, p_status_baru text,
  p_lat numeric default null, p_lng numeric default null, p_catatan text default null)
returns public.orders language plpgsql security definer set search_path = public as $$
declare o public.orders; v public.orders;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  select * into o from public.orders where id = p_order_id for update;
  if not found or o.mitra_id is distinct from auth.uid() then
    raise exception 'Order tidak ditemukan atau bukan milik Anda';
  end if;

  if o.status = 'diambil_mitra' and p_status_baru = 'menuju_lokasi' then
    null;
  elsif o.status = 'menuju_lokasi' and p_status_baru = 'dikerjakan' then
    if o.foto_sebelum_url is null then raise exception 'Unggah foto SEBELUM terlebih dahulu'; end if;
  elsif o.status = 'dikerjakan' and p_status_baru = 'menunggu_pembayaran' then
    if o.foto_sesudah_url is null then raise exception 'Unggah foto SESUDAH terlebih dahulu'; end if;
    if o.persetujuan_biaya = 'menunggu' then
      raise exception 'Biaya tambahan masih menunggu persetujuan pelanggan';
    end if;
  else
    raise exception 'Transisi status tidak diizinkan: % -> %', o.status, p_status_baru;
  end if;

  perform set_config('app.catatan', coalesce(p_catatan, ''), true);
  update public.orders
     set status = p_status_baru,
         mitra_lat = case when p_status_baru = 'menuju_lokasi' and p_lat is not null and p_lng is not null then p_lat else mitra_lat end,
         mitra_lng = case when p_status_baru = 'menuju_lokasi' and p_lat is not null and p_lng is not null then p_lng else mitra_lng end,
         mitra_snapshot_at = case when p_status_baru = 'menuju_lokasi' and p_lat is not null and p_lng is not null then now() else mitra_snapshot_at end
   where id = p_order_id
  returning * into v;
  return v;
end $$;

-- C8. batalkan_order_mitra  (reset data mitra + biaya jarak, hitung ulang kedaluwarsa)
create or replace function public.batalkan_order_mitra(p_order_id uuid, p_alasan text)
returns public.orders language plpgsql security definer set search_path = public as $$
declare o public.orders; v public.orders; v_exp timestamptz;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  if p_alasan is null or length(btrim(p_alasan)) = 0 then raise exception 'Alasan pembatalan wajib diisi'; end if;

  select * into o from public.orders where id = p_order_id for update;
  if not found or o.mitra_id is distinct from auth.uid() then
    raise exception 'Order tidak ditemukan atau bukan milik Anda';
  end if;
  if o.status not in ('diambil_mitra','menuju_lokasi') then
    raise exception 'Order tidak dapat dibatalkan pada status %', o.status;
  end if;

  insert into public.mitra_cancel_log (order_id, mitra_id, alasan) values (o.id, auth.uid(), btrim(p_alasan));

  v_exp := least(now() + make_interval(mins => public.app_setting_num('kedaluwarsa_menit')::int),
                 o.jadwal - interval '1 hour');

  perform set_config('app.catatan', 'Dibatalkan mitra: ' || btrim(p_alasan), true);
  update public.orders
     set status = 'menunggu_mitra', mitra_id = null,
         mitra_lat = null, mitra_lng = null, mitra_snapshot_at = null,
         jarak_mitra_km = null, biaya_jarak = 0, harga_final = estimasi_harga,
         foto_sebelum_url = null, foto_sesudah_url = null,
         kedaluwarsa_at = v_exp
   where id = p_order_id
  returning * into v;

  if v.kedaluwarsa_at <= now() then   -- sudah lewat -> langsung kedaluwarsa
    perform set_config('app.catatan', 'Kedaluwarsa setelah pembatalan mitra', true);
    update public.orders set status = 'kedaluwarsa' where id = p_order_id returning * into v;
  end if;
  return v;
end $$;

-- C9. ajukan_biaya_tambahan
create or replace function public.ajukan_biaya_tambahan(p_order_id uuid, p_nominal numeric, p_alasan text)
returns public.orders language plpgsql security definer set search_path = public as $$
declare o public.orders; v public.orders; v_maks numeric;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  select * into o from public.orders where id = p_order_id for update;
  if not found or o.mitra_id is distinct from auth.uid() then
    raise exception 'Order tidak ditemukan atau bukan milik Anda';
  end if;
  if o.status <> 'dikerjakan' then raise exception 'Biaya tambahan hanya bisa diajukan saat status dikerjakan'; end if;
  if o.persetujuan_biaya <> 'tidak_ada' then raise exception 'Biaya tambahan sudah pernah diajukan untuk order ini'; end if;
  if p_alasan is null or length(btrim(p_alasan)) = 0 then raise exception 'Alasan wajib diisi'; end if;
  if p_nominal is null or p_nominal <= 0 then raise exception 'Nominal harus lebih dari 0'; end if;
  v_maks := o.estimasi_harga * public.app_setting_num('batas_biaya_tambahan_persen') / 100;
  if p_nominal > v_maks then
    raise exception 'Biaya tambahan maksimal Rp% (50%% dari estimasi)', to_char(floor(v_maks), 'FM999G999G999');
  end if;

  update public.orders
     set biaya_tambahan = p_nominal, alasan_biaya = btrim(p_alasan),
         biaya_diajukan_at = now(), persetujuan_biaya = 'menunggu'
   where id = p_order_id
  returning * into v;
  return v;
end $$;

-- C10. putuskan_biaya_tambahan
create or replace function public.putuskan_biaya_tambahan(p_order_id uuid, p_setuju boolean)
returns public.orders language plpgsql security definer set search_path = public as $$
declare v public.orders;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  perform public.expire_stale_orders();         -- timeout 30 menit diterapkan dulu
  if p_setuju then
    update public.orders
       set persetujuan_biaya = 'disetujui', harga_final = harga_final + biaya_tambahan
     where id = p_order_id and pelanggan_id = auth.uid() and persetujuan_biaya = 'menunggu'
    returning * into v;
  else
    update public.orders
       set persetujuan_biaya = 'ditolak', biaya_tambahan = 0
     where id = p_order_id and pelanggan_id = auth.uid() and persetujuan_biaya = 'menunggu'
    returning * into v;
  end if;
  if not found then raise exception 'Tidak ada biaya tambahan yang menunggu keputusan (mungkin sudah lewat batas waktu)'; end if;
  return v;
end $$;

-- C11. konfirmasi_pembayaran
create or replace function public.konfirmasi_pembayaran(p_payment_id uuid, p_terima boolean, p_alasan_tolak text default null)
returns public.payments language plpgsql security definer set search_path = public as $$
declare pay public.payments; o public.orders; v public.payments;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  select * into pay from public.payments where id = p_payment_id for update;
  if not found then raise exception 'Pembayaran tidak ditemukan'; end if;
  select * into o from public.orders where id = pay.order_id for update;
  if not (o.mitra_id = auth.uid() or public.is_admin()) then
    raise exception 'Anda tidak berwenang mengonfirmasi pembayaran ini';
  end if;
  if o.status <> 'menunggu_pembayaran' then raise exception 'Order tidak berstatus menunggu_pembayaran'; end if;
  if pay.status <> 'menunggu_verifikasi' then raise exception 'Pembayaran sudah diproses'; end if;
  if pay.metode = 'transfer' and pay.bukti_url is null then raise exception 'Bukti transfer kosong'; end if;

  if p_terima then
    update public.payments set status = 'lunas', verified_by = auth.uid() where id = pay.id returning * into v;
    perform set_config('app.catatan', 'Pembayaran lunas (' || pay.metode || ')', true);
    update public.orders set status = 'selesai' where id = o.id;
  else
    if p_alasan_tolak is null or length(btrim(p_alasan_tolak)) = 0 then raise exception 'Alasan penolakan wajib diisi'; end if;
    update public.payments set status = 'ditolak', verified_by = auth.uid(), alasan_tolak = btrim(p_alasan_tolak)
     where id = pay.id returning * into v;
  end if;
  return v;
end $$;

-- C12. ajukan_komplain  (jendela: diambil_mitra s.d. selesai + 3 hari)
create or replace function public.ajukan_komplain(p_order_id uuid, p_isi text)
returns public.complaints language plpgsql security definer set search_path = public as $$
declare o public.orders; v public.complaints; t_selesai timestamptz;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  if p_isi is null or length(btrim(p_isi)) = 0 then raise exception 'Isi komplain wajib diisi'; end if;
  select * into o from public.orders where id = p_order_id and pelanggan_id = auth.uid();
  if not found then raise exception 'Order tidak ditemukan'; end if;

  if o.status in ('diambil_mitra','menuju_lokasi','dikerjakan','menunggu_pembayaran') then
    null;
  elsif o.status = 'selesai' then
    select max(created_at) into t_selesai from public.order_status_history
     where order_id = o.id and status = 'selesai';
    if t_selesai is null or now() > t_selesai + make_interval(days => public.app_setting_num('komplain_maks_hari')::int) then
      raise exception 'Batas waktu komplain (% hari setelah selesai) sudah lewat',
        public.app_setting_num('komplain_maks_hari')::int;
    end if;
  else
    raise exception 'Komplain hanya bisa diajukan setelah order diambil mitra';
  end if;

  insert into public.complaints (order_id, pelapor_id, isi) values (o.id, auth.uid(), btrim(p_isi))
  returning * into v;
  return v;
end $$;

-- C13. tanggapi_komplain (Admin)
create or replace function public.tanggapi_komplain(p_complaint_id uuid, p_tindakan text, p_tanggapan text)
returns public.complaints language plpgsql security definer set search_path = public as $$
declare c public.complaints; o public.orders; v public.complaints;
begin
  if not public.is_admin() then raise exception 'Hanya Admin yang dapat menanggapi komplain'; end if;
  if p_tindakan not in ('ditolak','peringatan_mitra','suspend_mitra','koreksi_harga','dispute') then
    raise exception 'Tindakan tidak valid';
  end if;
  if p_tanggapan is null or length(btrim(p_tanggapan)) = 0 then raise exception 'Tanggapan wajib diisi'; end if;

  select * into c from public.complaints where id = p_complaint_id for update;
  if not found then raise exception 'Komplain tidak ditemukan'; end if;
  select * into o from public.orders where id = c.order_id for update;

  if p_tindakan = 'dispute' then
    perform set_config('app.catatan', 'Dispute ditetapkan Admin', true);
    update public.orders set status = 'dispute' where id = o.id and status <> 'dispute';
  elsif p_tindakan = 'suspend_mitra' then
    if o.mitra_id is null then raise exception 'Order ini tidak memiliki mitra'; end if;
    update public.profiles set is_suspended = true, is_online = false where id = o.mitra_id;
  end if;

  update public.complaints
     set tindakan_admin = p_tindakan, tanggapan_admin = btrim(p_tanggapan),
         status = case when p_tindakan = 'dispute' then 'diproses' else 'selesai' end
   where id = c.id
  returning * into v;
  return v;
end $$;

-- ---------------------------------------------------------------------
-- D. Hak eksekusi: hanya pengguna login (bukan anon)
-- ---------------------------------------------------------------------
do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as sig
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in ('is_admin','is_mitra','app_setting_num','haversine_km','hitung_biaya_jarak',
                         'server_time','expire_stale_orders','buat_order','batalkan_order_pelanggan',
                         'ambil_order','simpan_foto_kerja','ubah_status_order','batalkan_order_mitra',
                         'ajukan_biaya_tambahan','putuskan_biaya_tambahan','konfirmasi_pembayaran',
                         'ajukan_komplain','tanggapi_komplain')
  loop
    execute format('revoke all on function %s from public, anon', r.sig);
    execute format('grant execute on function %s to authenticated', r.sig);
  end loop;
end $$;
