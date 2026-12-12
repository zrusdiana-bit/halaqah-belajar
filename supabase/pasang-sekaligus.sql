-- Dibuat otomatis oleh scripts/gabung-sql.sh. Jangan diubah langsung.
-- Tempel seluruh isi berkas ini di Supabase > SQL Editor, lalu klik Run (cukup sekali).

-- ===== 20261210000001_skema.sql =====
-- Skema utama website belajar murid
create type public.peran as enum ('murid', 'admin');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.peran not null default 'murid',
  email text,
  nama_lengkap text not null default '',
  nama_panggilan text,
  jenis_kelamin text check (jenis_kelamin in ('L', 'P')),
  tanggal_lahir date,
  no_wa text,
  nama_wali text,
  no_wali text,
  alamat text,
  created_at timestamptz not null default now()
);

create table public.masjid (
  id uuid primary key default gen_random_uuid(),
  nama text not null check (length(trim(nama)) > 0),
  alamat text,
  created_at timestamptz not null default now()
);

create table public.halaqah (
  id uuid primary key default gen_random_uuid(),
  masjid_id uuid not null references public.masjid (id) on delete cascade,
  nama text not null check (length(trim(nama)) > 0),
  kode text not null unique check (kode ~ '^[A-HJKMNP-Z2-9]{6}$'),
  created_at timestamptz not null default now()
);

create table public.anggota_halaqah (
  halaqah_id uuid not null references public.halaqah (id) on delete cascade,
  murid_id uuid not null references public.profiles (id) on delete cascade,
  bergabung_pada timestamptz not null default now(),
  primary key (halaqah_id, murid_id)
);
create index on public.anggota_halaqah (murid_id);

create table public.jadwal (
  id uuid primary key default gen_random_uuid(),
  halaqah_id uuid not null references public.halaqah (id) on delete cascade,
  hari smallint not null check (hari between 0 and 6),
  jam_mulai time not null,
  jam_selesai time not null,
  tema text,
  check (jam_selesai > jam_mulai)
);
create index on public.jadwal (halaqah_id);

create table public.pengumuman (
  id uuid primary key default gen_random_uuid(),
  halaqah_id uuid not null references public.halaqah (id) on delete cascade,
  isi text not null check (length(trim(isi)) > 0),
  berlaku_sampai date not null,
  created_at timestamptz not null default now()
);
create index on public.pengumuman (halaqah_id);

create table public.materi (
  id uuid primary key default gen_random_uuid(),
  halaqah_id uuid not null references public.halaqah (id) on delete cascade,
  judul text not null check (length(trim(judul)) > 0),
  tanggal date not null,
  ringkasan text,
  pdf_path text,
  tautan_media text,
  created_at timestamptz not null default now()
);
create index on public.materi (halaqah_id);

create table public.soal_set (
  id uuid primary key default gen_random_uuid(),
  materi_id uuid not null references public.materi (id) on delete cascade,
  judul text not null check (length(trim(judul)) > 0),
  dibuka_pada timestamptz not null,
  ditutup_pada timestamptz not null,
  created_at timestamptz not null default now(),
  check (ditutup_pada > dibuka_pada)
);
create index on public.soal_set (materi_id);

create table public.soal (
  id uuid primary key default gen_random_uuid(),
  soal_set_id uuid not null references public.soal_set (id) on delete cascade,
  urutan smallint not null default 0,
  pertanyaan text not null check (length(trim(pertanyaan)) > 0),
  pilihan text[] not null check (array_length(pilihan, 1) between 2 and 5),
  kunci smallint not null,
  check (kunci >= 0 and kunci < array_length(pilihan, 1))
);
create index on public.soal (soal_set_id);

create table public.jawaban (
  id uuid primary key default gen_random_uuid(),
  soal_set_id uuid not null references public.soal_set (id) on delete cascade,
  murid_id uuid not null references public.profiles (id) on delete cascade,
  jawaban jsonb not null default '{}'::jsonb,
  benar smallint not null,
  total smallint not null,
  skor smallint not null check (skor between 0 and 100),
  dikirim_pada timestamptz not null default now(),
  unique (soal_set_id, murid_id)
);
create index on public.jawaban (murid_id);

create table public.murajaah (
  id uuid primary key default gen_random_uuid(),
  murid_id uuid not null references public.profiles (id) on delete cascade,
  tanggal date not null,
  surat smallint not null check (surat between 1 and 114),
  ayat_dari smallint not null check (ayat_dari >= 1),
  ayat_sampai smallint not null,
  jenis text not null check (jenis in ('ziyadah', 'murajaah')),
  penilaian text not null check (penilaian in ('lancar', 'kurang_lancar', 'ulang')),
  disimak boolean not null default false,
  catatan_ustadz text,
  created_at timestamptz not null default now()
);
create index on public.murajaah (murid_id, tanggal desc);

-- Profil dibuat otomatis saat akun didaftarkan
create function public.buat_profil_baru() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email, nama_lengkap)
  values (new.id, new.email, coalesce(new.raw_user_meta_data ->> 'nama_lengkap', ''));
  return new;
end $$;

create trigger saat_akun_dibuat after insert on auth.users
  for each row execute function public.buat_profil_baru();

-- ===== 20261210000002_keamanan.sql =====
-- Aturan keamanan (Row Level Security): murid hanya melihat datanya sendiri
-- dan data halaqah yang ia ikuti; admin (ustadz) melihat semuanya.

create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin')
$$;

create function public.is_anggota(h uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.is_admin()
      or exists (select 1 from public.anggota_halaqah where halaqah_id = h and murid_id = auth.uid())
$$;

alter table public.profiles enable row level security;
alter table public.masjid enable row level security;
alter table public.halaqah enable row level security;
alter table public.anggota_halaqah enable row level security;
alter table public.jadwal enable row level security;
alter table public.pengumuman enable row level security;
alter table public.materi enable row level security;
alter table public.soal_set enable row level security;
alter table public.soal enable row level security;
alter table public.jawaban enable row level security;
alter table public.murajaah enable row level security;

-- profiles
create policy profil_baca on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy profil_ubah on public.profiles for update to authenticated
  using (id = auth.uid() or public.is_admin()) with check (id = auth.uid() or public.is_admin());
create policy profil_hapus on public.profiles for delete to authenticated using (public.is_admin());

create function public.jaga_profil() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.role is distinct from old.role and auth.uid() is not null and not public.is_admin() then
    raise exception 'PERAN_TIDAK_BOLEH_DIUBAH';
  end if;
  new.id := old.id;
  new.email := old.email;
  return new;
end $$;
create trigger jaga_profil before update on public.profiles
  for each row execute function public.jaga_profil();

-- masjid: semua yang sudah masuk boleh membaca nama masjid
create policy masjid_baca on public.masjid for select to authenticated using (true);
create policy masjid_admin on public.masjid for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- halaqah
create policy halaqah_baca on public.halaqah for select to authenticated using (public.is_anggota(id));
create policy halaqah_admin on public.halaqah for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- anggota_halaqah: bergabung hanya lewat fungsi gabung_halaqah
create policy anggota_baca on public.anggota_halaqah for select to authenticated
  using (murid_id = auth.uid() or public.is_admin());
create policy anggota_admin on public.anggota_halaqah for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- jadwal, pengumuman, materi
create policy jadwal_baca on public.jadwal for select to authenticated using (public.is_anggota(halaqah_id));
create policy jadwal_admin on public.jadwal for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy pengumuman_baca on public.pengumuman for select to authenticated using (public.is_anggota(halaqah_id));
create policy pengumuman_admin on public.pengumuman for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy materi_baca on public.materi for select to authenticated using (public.is_anggota(halaqah_id));
create policy materi_admin on public.materi for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- soal_set
create policy soal_set_baca on public.soal_set for select to authenticated
  using (public.is_anggota((select m.halaqah_id from public.materi m where m.id = materi_id)));
create policy soal_set_admin on public.soal_set for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- soal: tabel asli (berisi kunci) hanya untuk admin
create policy soal_admin on public.soal for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- jawaban: ditulis hanya lewat fungsi kirim_jawaban
create policy jawaban_baca on public.jawaban for select to authenticated
  using (murid_id = auth.uid() or public.is_admin());
create policy jawaban_hapus on public.jawaban for delete to authenticated using (public.is_admin());

-- murajaah
create policy murajaah_baca on public.murajaah for select to authenticated
  using (murid_id = auth.uid() or public.is_admin());
create policy murajaah_tambah on public.murajaah for insert to authenticated
  with check (murid_id = auth.uid() or public.is_admin());
create policy murajaah_ubah on public.murajaah for update to authenticated
  using (murid_id = auth.uid() or public.is_admin()) with check (murid_id = auth.uid() or public.is_admin());
create policy murajaah_hapus on public.murajaah for delete to authenticated
  using (murid_id = auth.uid() or public.is_admin());

create function public.jaga_murajaah() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  -- auth.uid() kosong = dijalankan dari SQL editor/server, bukan dari murid
  if auth.uid() is not null and not public.is_admin() then
    if tg_op = 'INSERT' then
      new.disimak := false;
      new.catatan_ustadz := null;
    else
      new.disimak := old.disimak;
      new.catatan_ustadz := old.catatan_ustadz;
      new.murid_id := old.murid_id;
    end if;
  end if;
  return new;
end $$;
create trigger jaga_murajaah before insert or update on public.murajaah
  for each row execute function public.jaga_murajaah();

-- Tampilan soal untuk murid: tanpa kunci, hanya setelah dibuka
create view public.soal_murid as
  select s.id, s.soal_set_id, s.urutan, s.pertanyaan, s.pilihan
  from public.soal s
  join public.soal_set ss on ss.id = s.soal_set_id
  join public.materi m on m.id = ss.materi_id
  where ss.dibuka_pada <= now() and public.is_anggota(m.halaqah_id);

-- Kunci jawaban untuk murid: hanya setelah soal ditutup
create view public.kunci_murid as
  select s.id as soal_id, s.soal_set_id, s.kunci
  from public.soal s
  join public.soal_set ss on ss.id = s.soal_set_id
  join public.materi m on m.id = ss.materi_id
  where ss.ditutup_pada < now() and public.is_anggota(m.halaqah_id);

revoke all on public.soal_murid, public.kunci_murid from anon;
grant select on public.soal_murid, public.kunci_murid to authenticated;

-- Pengunjung tanpa akun tidak mendapat akses ke tabel mana pun
revoke all on all tables in schema public from anon;

-- ===== 20261210000003_gabung_halaqah.sql =====
-- Murid bergabung ke halaqah dengan kode yang dibagikan Ustadz
create function public.gabung_halaqah(p_kode text)
returns table (halaqah_id uuid, nama text, masjid text)
language plpgsql security definer set search_path = '' as $$
declare
  h record;
  k text := upper(regexp_replace(coalesce(p_kode, ''), '[\s-]', '', 'g'));
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;
  select q.id, q.nama, m.nama as masjid into h
    from public.halaqah q join public.masjid m on m.id = q.masjid_id
   where q.kode = k;
  if not found then raise exception 'KODE_TIDAK_DITEMUKAN'; end if;
  insert into public.anggota_halaqah (halaqah_id, murid_id) values (h.id, auth.uid())
    on conflict do nothing;
  return query select h.id, h.nama, h.masjid;
end $$;

revoke execute on function public.gabung_halaqah(text) from public, anon;
grant execute on function public.gabung_halaqah(text) to authenticated;

-- ===== 20261210000004_kode_halaqah.sql =====
-- Kode halaqah acak 6 karakter (tanpa huruf/angka yang mirip: I, L, O, 0, 1)
create function public.buat_kode_halaqah() returns text
language plpgsql volatile set search_path = '' as $$
declare
  huruf constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  k text;
begin
  loop
    k := '';
    for i in 1..6 loop
      k := k || substr(huruf, 1 + floor(random() * length(huruf))::int, 1);
    end loop;
    exit when not exists (select 1 from public.halaqah where kode = k);
  end loop;
  return k;
end $$;

alter table public.halaqah alter column kode set default public.buat_kode_halaqah();

-- ===== 20261210000005_penyimpanan.sql =====
-- Penyimpanan PDF bahan kajian (hanya di Supabase; dilewati oleh uji lokal).
-- Berkas disimpan di folder bernama id halaqah: <halaqah_id>/<nama>.pdf
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('materi', 'materi', false, 10485760, array['application/pdf'])
on conflict (id) do nothing;

create policy materi_pdf_baca on storage.objects for select to authenticated
  using (bucket_id = 'materi' and public.is_anggota(((storage.foldername(name))[1])::uuid));

create policy materi_pdf_admin_tambah on storage.objects for insert to authenticated
  with check (bucket_id = 'materi' and public.is_admin());

create policy materi_pdf_admin_ubah on storage.objects for update to authenticated
  using (bucket_id = 'materi' and public.is_admin());

create policy materi_pdf_admin_hapus on storage.objects for delete to authenticated
  using (bucket_id = 'materi' and public.is_admin());

-- ===== 20261210000006_kirim_jawaban.sql =====
-- Murid mengirim jawaban pilihan ganda; nilai dihitung di database
-- sehingga kunci jawaban tidak pernah dikirim ke browser.
create function public.kirim_jawaban(p_soal_set_id uuid, p_jawaban jsonb)
returns table (benar int, total int, skor int)
language plpgsql security definer set search_path = '' as $$
declare
  s record;
  v_benar int;
  v_total int;
  v_skor int;
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;

  select ss.dibuka_pada, ss.ditutup_pada, m.halaqah_id into s
    from public.soal_set ss join public.materi m on m.id = ss.materi_id
   where ss.id = p_soal_set_id;
  if not found or not exists (
    select 1 from public.anggota_halaqah a where a.halaqah_id = s.halaqah_id and a.murid_id = auth.uid()
  ) then
    raise exception 'BUKAN_ANGGOTA';
  end if;
  if now() < s.dibuka_pada then raise exception 'BELUM_DIBUKA'; end if;
  if now() >= s.ditutup_pada then raise exception 'SUDAH_DITUTUP'; end if;
  if exists (select 1 from public.jawaban j where j.soal_set_id = p_soal_set_id and j.murid_id = auth.uid()) then
    raise exception 'SUDAH_DIKERJAKAN';
  end if;

  select count(*), count(*) filter (where (coalesce(p_jawaban, '{}'::jsonb) ->> q.id::text) = q.kunci::text)
    into v_total, v_benar
    from public.soal q where q.soal_set_id = p_soal_set_id;
  if v_total = 0 then raise exception 'SOAL_KOSONG'; end if;
  v_skor := round(v_benar * 100.0 / v_total);

  begin
    insert into public.jawaban (soal_set_id, murid_id, jawaban, benar, total, skor)
    values (p_soal_set_id, auth.uid(), coalesce(p_jawaban, '{}'::jsonb), v_benar, v_total, v_skor);
  exception when unique_violation then
    raise exception 'SUDAH_DIKERJAKAN';
  end;

  return query select v_benar, v_total, v_skor;
end $$;

revoke execute on function public.kirim_jawaban(uuid, jsonb) from public, anon;
grant execute on function public.kirim_jawaban(uuid, jsonb) to authenticated;

-- ===== 20261210000007_murajaah.sql =====
-- Jumlah ayat per surah, untuk memeriksa catatan murajaah
create table public.quran_ayat (
  surat smallint primary key check (surat between 1 and 114),
  jumlah smallint not null
);
insert into public.quran_ayat (surat, jumlah) values
  (1, 7), (2, 286), (3, 200), (4, 176), (5, 120), (6, 165), (7, 206), (8, 75), (9, 129), (10, 109),
  (11, 123), (12, 111), (13, 43), (14, 52), (15, 99), (16, 128), (17, 111), (18, 110), (19, 98), (20, 135),
  (21, 112), (22, 78), (23, 118), (24, 64), (25, 77), (26, 227), (27, 93), (28, 88), (29, 69), (30, 60),
  (31, 34), (32, 30), (33, 73), (34, 54), (35, 45), (36, 83), (37, 182), (38, 88), (39, 75), (40, 85),
  (41, 54), (42, 53), (43, 89), (44, 59), (45, 37), (46, 35), (47, 38), (48, 29), (49, 18), (50, 45),
  (51, 60), (52, 49), (53, 62), (54, 55), (55, 78), (56, 96), (57, 29), (58, 22), (59, 24), (60, 13),
  (61, 14), (62, 11), (63, 11), (64, 18), (65, 12), (66, 12), (67, 30), (68, 52), (69, 52), (70, 44),
  (71, 28), (72, 28), (73, 20), (74, 56), (75, 40), (76, 31), (77, 50), (78, 40), (79, 46), (80, 42),
  (81, 29), (82, 19), (83, 36), (84, 25), (85, 22), (86, 17), (87, 19), (88, 26), (89, 30), (90, 20),
  (91, 15), (92, 21), (93, 11), (94, 8), (95, 8), (96, 19), (97, 5), (98, 8), (99, 8), (100, 11),
  (101, 11), (102, 8), (103, 3), (104, 9), (105, 5), (106, 4), (107, 7), (108, 3), (109, 6), (110, 3),
  (111, 5), (112, 4), (113, 5), (114, 6);

alter table public.quran_ayat enable row level security;
create policy quran_ayat_baca on public.quran_ayat for select to authenticated using (true);
revoke all on public.quran_ayat from anon;

create function public.cek_rentang_ayat() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.ayat_sampai < new.ayat_dari
     or new.ayat_sampai > (select q.jumlah from public.quran_ayat q where q.surat = new.surat) then
    raise exception 'AYAT_TIDAK_VALID';
  end if;
  return new;
end $$;

create trigger cek_rentang_ayat before insert or update on public.murajaah
  for each row execute function public.cek_rentang_ayat();

-- ===== 20261210000008_kunci_murajaah_disimak.sql =====
-- Setelah disimak Ustadz, catatan murajaah tidak bisa diubah atau dihapus murid.
drop policy murajaah_ubah on public.murajaah;
drop policy murajaah_hapus on public.murajaah;

create policy murajaah_ubah on public.murajaah for update to authenticated
  using ((murid_id = auth.uid() and not disimak) or public.is_admin())
  with check (murid_id = auth.uid() or public.is_admin());
create policy murajaah_hapus on public.murajaah for delete to authenticated
  using ((murid_id = auth.uid() and not disimak) or public.is_admin());

-- ===== 20261212000009_hak_akses.sql =====
-- Proyek Supabase baru tidak otomatis memberi hak tabel kepada pengguna yang login.
-- Beri hak secara eksplisit; Row Level Security tetap membatasi baris yang boleh disentuh.
grant usage on schema public to authenticated;

grant select, insert, update, delete on
  public.profiles, public.masjid, public.halaqah, public.anggota_halaqah,
  public.jadwal, public.pengumuman, public.materi, public.soal_set, public.soal,
  public.jawaban, public.murajaah
to authenticated;
grant select on public.quran_ayat, public.soal_murid, public.kunci_murid to authenticated;

grant execute on function
  public.is_admin(), public.is_anggota(uuid), public.buat_kode_halaqah(),
  public.gabung_halaqah(text), public.kirim_jawaban(uuid, jsonb)
to authenticated;

-- Pengunjung tanpa login tetap tanpa akses
revoke all on all tables in schema public from anon;
