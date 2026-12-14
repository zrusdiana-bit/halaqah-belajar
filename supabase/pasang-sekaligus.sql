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

-- ===== 20261213000010_kelas_online.sql =====
-- Kelas online (halaman info kelas, tes harian, kuis, peringkat, sertifikat).
-- Semua objek berawalan ko_ agar terpisah dari tabel halaqah.

-- Akun yang mendaftar dari kelas online tidak perlu profil murid halaqah.
create or replace function public.buat_profil_baru() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(new.raw_user_meta_data ->> 'aplikasi', '') = 'kelas_online' then return new; end if;
  insert into public.profiles (id, email, nama_lengkap)
  values (new.id, new.email, coalesce(new.raw_user_meta_data ->> 'nama_lengkap', ''));
  return new;
end $$;

create table public.ko_pengaturan (
  id smallint primary key default 1 check (id = 1),
  data jsonb not null
);

create table public.ko_kunci (
  bab smallint not null,
  no smallint not null,
  kunci smallint not null,
  primary key (bab, no)
);

create table public.ko_peserta (
  id uuid primary key references auth.users (id) on delete cascade,
  nama text not null check (length(trim(nama)) between 1 and 100),
  nama_sert text not null check (length(trim(nama_sert)) between 1 and 100),
  jk text not null check (jk in ('L', 'P')),
  wa text not null check (length(wa) between 9 and 20),
  kota text not null default '',
  email text,
  angkatan text not null,
  created_at timestamptz not null default now()
);

create table public.ko_tes (
  id bigint generated always as identity primary key,
  peserta_id uuid not null references public.ko_peserta (id) on delete cascade,
  bab smallint not null,
  nilai smallint not null check (nilai between 0 and 100),
  created_at timestamptz not null default now()
);
create index on public.ko_tes (peserta_id, bab);

create table public.ko_ujian (
  id bigint generated always as identity primary key,
  peserta_id uuid not null references public.ko_peserta (id) on delete cascade,
  nilai smallint not null check (nilai between 0 and 100),
  created_at timestamptz not null default now()
);

create table public.ko_kuis (
  peserta_id uuid primary key references public.ko_peserta (id) on delete cascade,
  poin int not null default 0,
  updated_at timestamptz not null default now()
);

create table public.ko_sertifikat (
  kode text primary key,
  peserta_id uuid not null unique references public.ko_peserta (id) on delete cascade,
  nama text not null,
  kelas text not null,
  angkatan text not null,
  nilai smallint not null,
  terbit timestamptz not null default now()
);

create table public.ko_ulasan (
  peserta_id uuid primary key references public.ko_peserta (id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  teks text not null check (length(trim(teks)) between 1 and 600),
  tampil boolean not null default false,
  created_at timestamptz not null default now()
);

-- Baca langsung hanya data sendiri (admin halaqah melihat semua). Menulis hanya lewat fungsi di bawah.
alter table public.ko_pengaturan enable row level security;
alter table public.ko_kunci enable row level security;
alter table public.ko_peserta enable row level security;
alter table public.ko_tes enable row level security;
alter table public.ko_ujian enable row level security;
alter table public.ko_kuis enable row level security;
alter table public.ko_sertifikat enable row level security;
alter table public.ko_ulasan enable row level security;
create policy baca on public.ko_peserta for select to authenticated using (id = auth.uid() or public.is_admin());
create policy baca on public.ko_tes for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
create policy baca on public.ko_ujian for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
create policy baca on public.ko_kuis for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
create policy baca on public.ko_sertifikat for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
create policy baca on public.ko_ulasan for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
grant select on public.ko_peserta, public.ko_tes, public.ko_ujian, public.ko_kuis, public.ko_sertifikat, public.ko_ulasan to authenticated;

-- ===== alat bantu =====
create function public.ko_atur() returns jsonb
language sql stable security definer set search_path = '' as $$
  select data from public.ko_pengaturan where id = 1
$$;

create function public.ko_jumlah_bab() returns int
language sql stable security definer set search_path = '' as $$
  select coalesce(max(bab), 0)::int from public.ko_kunci
$$;

-- Nilai akhir = 70% rata-rata nilai terbaik tes harian (semua bab) + 30% nilai terbaik ujian
create function public.ko_nilai(p uuid, out selesai int, out rata int, out ujian int, out akhir int)
language plpgsql stable security definer set search_path = '' as $$
declare n int := public.ko_jumlah_bab(); jml numeric;
begin
  select count(*), coalesce(sum(b), 0) into selesai, jml
    from (select max(nilai) b from public.ko_tes where peserta_id = p group by bab) t;
  rata := round(jml / greatest(n, 1));
  select coalesce(max(nilai), 0) into ujian from public.ko_ujian where peserta_id = p;
  akhir := round(jml / greatest(n, 1) * 0.7 + ujian * 0.3);
end $$;

create function public.ko_wajib_peserta() returns public.ko_peserta
language plpgsql stable security definer set search_path = '' as $$
declare r public.ko_peserta;
begin
  select * into r from public.ko_peserta where id = auth.uid();
  if r.id is null then raise exception 'BELUM_TERDAFTAR'; end if;
  return r;
end $$;

-- ===== untuk pengunjung (tanpa login) =====
create function public.ko_status() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'atur', public.ko_atur(),
    'bab', public.ko_jumlah_bab(),
    'terisi', (select count(*) from public.ko_peserta where angkatan = public.ko_atur() ->> 'angkatan'),
    'ulasan', coalesce((select jsonb_agg(jsonb_build_object('nama', p.nama, 'kota', p.kota, 'rating', u.rating, 'teks', u.teks) order by u.created_at desc)
                 from public.ko_ulasan u join public.ko_peserta p on p.id = u.peserta_id where u.tampil), '[]'::jsonb))
$$;

create function public.ko_cek_sertifikat(kode text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('nama', s.nama, 'kelas', s.kelas, 'angkatan', s.angkatan, 'nilai', s.nilai, 'terbit', s.terbit)
  from public.ko_sertifikat s where s.kode = upper(trim(ko_cek_sertifikat.kode))
$$;

-- ===== peserta =====
create function public.ko_daftar(nama text, nama_sert text, jk text, wa text, kota text) returns void
language plpgsql security definer set search_path = '' as $$
declare a jsonb := public.ko_atur(); terisi int; e text;
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;
  if exists (select 1 from public.ko_peserta where id = auth.uid()) then return; end if;
  if not coalesce((a ->> 'buka')::boolean, false) then raise exception 'PENDAFTARAN_DITUTUP'; end if;
  select count(*) into terisi from public.ko_peserta where angkatan = a ->> 'angkatan';
  if terisi >= coalesce((a ->> 'kuota')::int, 0) then raise exception 'KUOTA_PENUH'; end if;
  select email into e from auth.users where id = auth.uid();
  insert into public.ko_peserta (id, nama, nama_sert, jk, wa, kota, email, angkatan)
  values (auth.uid(), trim(nama), coalesce(nullif(trim(nama_sert), ''), trim(nama)), jk,
          regexp_replace(coalesce(wa, ''), '\D', '', 'g'), coalesce(trim(kota), ''), e, a ->> 'angkatan');
end $$;

create function public.ko_profil_simpan(nama text, nama_sert text, wa text, kota text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_peserta();
  update public.ko_peserta set nama = trim(ko_profil_simpan.nama),
    nama_sert = coalesce(nullif(trim(ko_profil_simpan.nama_sert), ''), trim(ko_profil_simpan.nama)),
    wa = regexp_replace(coalesce(ko_profil_simpan.wa, ''), '\D', '', 'g'), kota = coalesce(trim(ko_profil_simpan.kota), '')
  where id = auth.uid();
end $$;

create function public.ko_saya() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta; n record;
begin
  select * into p from public.ko_peserta where id = auth.uid();
  if p.id is null then return null; end if;
  select * into n from public.ko_nilai(p.id);
  return jsonb_build_object(
    'peserta', to_jsonb(p),
    'tes', coalesce((select jsonb_object_agg(bab, arr) from (select bab, jsonb_agg(nilai order by created_at) arr from public.ko_tes where peserta_id = p.id group by bab) t), '{}'::jsonb),
    'ujian', coalesce((select jsonb_agg(nilai order by created_at) from public.ko_ujian where peserta_id = p.id), '[]'::jsonb),
    'kuis', coalesce((select poin from public.ko_kuis where peserta_id = p.id), 0),
    'sertifikat', (select kode from public.ko_sertifikat where peserta_id = p.id),
    'ulasan', (select to_jsonb(u) from public.ko_ulasan u where peserta_id = p.id),
    'nilai', to_jsonb(n));
end $$;

-- Menilai jawaban di server; kunci tidak pernah dikirim sebelum jawaban masuk.
create function public.ko_kirim_tes(bab int, jawaban int[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); k int[]; benar int := 0; v int; i int;
begin
  if bab < 1 or bab > public.ko_jumlah_bab() then raise exception 'BAB_TIDAK_ADA'; end if;
  if bab > 1 and not exists (select 1 from public.ko_tes t where t.peserta_id = p.id and t.bab = ko_kirim_tes.bab - 1) then
    raise exception 'BAB_BELUM_TERBUKA'; end if;
  if (select count(*) from public.ko_tes t where t.peserta_id = p.id and t.bab = ko_kirim_tes.bab)
     >= coalesce((public.ko_atur() ->> 'kesempatan')::int, 3) then raise exception 'KESEMPATAN_HABIS'; end if;
  select array_agg(kunci order by no) into k from public.ko_kunci where ko_kunci.bab = ko_kirim_tes.bab;
  if coalesce(array_length(jawaban, 1), 0) <> array_length(k, 1) then raise exception 'JAWABAN_TIDAK_LENGKAP'; end if;
  for i in 1 .. array_length(k, 1) loop if jawaban[i] = k[i] then benar := benar + 1; end if; end loop;
  v := round(benar * 100.0 / array_length(k, 1));
  insert into public.ko_tes (peserta_id, bab, nilai) values (p.id, ko_kirim_tes.bab, v);
  return jsonb_build_object('nilai', v, 'benar', benar, 'kunci', to_jsonb(k));
end $$;

-- soal: [[bab, no], ...] satu soal dari setiap bab
create function public.ko_kirim_ujian(soal jsonb, jawaban int[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); a jsonb := public.ko_atur(); nb int := public.ko_jumlah_bab();
  k int[] := '{}'; benar int := 0; v int; i int; kk int; n record; kode text;
begin
  if (select count(distinct t.bab) from public.ko_tes t where t.peserta_id = p.id) < nb then raise exception 'TES_BELUM_LENGKAP'; end if;
  if (select count(*) from public.ko_ujian u where u.peserta_id = p.id) >= 2 then raise exception 'KESEMPATAN_HABIS'; end if;
  if jsonb_typeof(soal) <> 'array' or jsonb_array_length(soal) <> nb or coalesce(array_length(jawaban, 1), 0) <> nb
     or (select count(distinct (x ->> 0)::int) from jsonb_array_elements(soal) x where (x ->> 0)::int between 1 and nb) <> nb then
    raise exception 'SOAL_TIDAK_SAH'; end if;
  for i in 1 .. nb loop
    select kunci into kk from public.ko_kunci where bab = (soal -> (i - 1) ->> 0)::int and no = (soal -> (i - 1) ->> 1)::int;
    if kk is null then raise exception 'SOAL_TIDAK_SAH'; end if;
    k := k || kk;
    if jawaban[i] = kk then benar := benar + 1; end if;
  end loop;
  v := round(benar * 100.0 / nb);
  insert into public.ko_ujian (peserta_id, nilai) values (p.id, v);
  select * into n from public.ko_nilai(p.id);
  if n.akhir >= coalesce((a ->> 'batasLulus')::int, 70) then
    select s.kode into kode from public.ko_sertifikat s where s.peserta_id = p.id;
    if kode is null then
      kode := 'HB-' || coalesce(a ->> 'kode', 'KLS') || '-' || upper(substr(md5(gen_random_uuid()::text), 1, 6));
      insert into public.ko_sertifikat (kode, peserta_id, nama, kelas, angkatan, nilai)
      values (kode, p.id, p.nama_sert, a ->> 'nama', p.angkatan, n.akhir);
    else
      update public.ko_sertifikat set nilai = greatest(nilai, n.akhir) where peserta_id = p.id;
    end if;
  end if;
  return jsonb_build_object('nilai', v, 'benar', benar, 'kunci', to_jsonb(k), 'akhir', n.akhir, 'sertifikat', kode);
end $$;

create function public.ko_kuis_simpan(poin int) returns int
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); v int := least(greatest(coalesce(poin, 0), 0), 1500);
begin
  insert into public.ko_kuis (peserta_id, poin) values (p.id, v)
  on conflict (peserta_id) do update set poin = greatest(public.ko_kuis.poin, excluded.poin), updated_at = now();
  return (select k.poin from public.ko_kuis k where k.peserta_id = p.id);
end $$;

-- Kunci untuk kuis latihan: hanya bab yang tesnya sudah dikerjakan (pembahasannya pun sudah terlihat)
create function public.ko_kunci_latihan() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta();
begin
  return coalesce((select jsonb_object_agg(bab, ks) from (
    select k.bab, jsonb_agg(k.kunci order by k.no) ks from public.ko_kunci k
    where exists (select 1 from public.ko_tes t where t.peserta_id = p.id and t.bab = k.bab) group by k.bab) x), '{}'::jsonb);
end $$;

-- Peringkat seangkatan, ikhwan dan akhawat terpisah. Nomor WA tidak ditampilkan.
create function public.ko_peringkat() returns table (saya boolean, nama text, kota text, selesai int, nilai int, kuis int)
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta();
begin
  return query select x.id = p.id, x.nama, x.kota, (public.ko_nilai(x.id)).selesai, (public.ko_nilai(x.id)).akhir, coalesce(q.poin, 0)
    from public.ko_peserta x left join public.ko_kuis q on q.peserta_id = x.id
    where x.angkatan = p.angkatan and x.jk = p.jk;
end $$;

create function public.ko_ulasan_kirim(rating int, teks text) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta();
begin
  if not exists (select 1 from public.ko_sertifikat where peserta_id = p.id) then raise exception 'BELUM_LULUS'; end if;
  insert into public.ko_ulasan (peserta_id, rating, teks) values (p.id, rating, trim(teks))
  on conflict (peserta_id) do update set rating = excluded.rating, teks = excluded.teks, tampil = false, created_at = now();
end $$;

-- ===== admin (memakai peran admin website halaqah) =====
create function public.ko_admin_peserta() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'nama', x.nama, 'jk', x.jk, 'wa', x.wa, 'kota', x.kota, 'email', x.email,
      'angkatan', x.angkatan, 'nilai', to_jsonb(public.ko_nilai(x.id)), 'sertifikat', s.kode,
      'ulasan', case when u.peserta_id is null then null else jsonb_build_object('rating', u.rating, 'teks', u.teks, 'tampil', u.tampil) end)
      order by x.created_at desc)
    from public.ko_peserta x left join public.ko_sertifikat s on s.peserta_id = x.id left join public.ko_ulasan u on u.peserta_id = x.id), '[]'::jsonb);
end $$;

create function public.ko_admin_atur(data jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  if jsonb_typeof(data) <> 'object' then raise exception 'DATA_TIDAK_SAH'; end if;
  update public.ko_pengaturan set data = public.ko_pengaturan.data || ko_admin_atur.data where id = 1;
end $$;

create function public.ko_admin_ulasan(peserta uuid, tampil boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  update public.ko_ulasan set tampil = ko_admin_ulasan.tampil where peserta_id = peserta;
end $$;

create function public.ko_admin_reset_tes(peserta uuid, bab int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  delete from public.ko_tes t where t.peserta_id = peserta and t.bab = ko_admin_reset_tes.bab;
end $$;

-- Fungsi pembantu hanya dipakai dari dalam fungsi lain
revoke execute on function public.ko_atur(), public.ko_jumlah_bab(), public.ko_nilai(uuid), public.ko_wajib_peserta()
  from public, anon, authenticated;
revoke execute on function
  public.ko_daftar(text, text, text, text, text), public.ko_profil_simpan(text, text, text, text), public.ko_saya(),
  public.ko_kirim_tes(int, int[]), public.ko_kirim_ujian(jsonb, int[]), public.ko_kuis_simpan(int), public.ko_peringkat(), public.ko_kunci_latihan(),
  public.ko_ulasan_kirim(int, text), public.ko_admin_peserta(), public.ko_admin_atur(jsonb), public.ko_admin_ulasan(uuid, boolean),
  public.ko_admin_reset_tes(uuid, int)
from public, anon;
grant execute on function public.ko_status(), public.ko_cek_sertifikat(text) to anon, authenticated;
grant execute on function
  public.ko_daftar(text, text, text, text, text), public.ko_profil_simpan(text, text, text, text), public.ko_saya(),
  public.ko_kirim_tes(int, int[]), public.ko_kirim_ujian(jsonb, int[]), public.ko_kuis_simpan(int), public.ko_peringkat(), public.ko_kunci_latihan(),
  public.ko_ulasan_kirim(int, text), public.ko_admin_peserta(), public.ko_admin_atur(jsonb), public.ko_admin_ulasan(uuid, boolean),
  public.ko_admin_reset_tes(uuid, int)
to authenticated;

-- ===== isi awal: kelas contoh "Dasar-Dasar Nahwu" (bisa diubah dari panel admin) =====
insert into public.ko_pengaturan (id, data) values (1, $json${"kode": "NHW", "nama": "Dasar-Dasar Nahwu", "judulArab": "مَبَادِئُ النَّحْوِ", "tagline": "Kelas online 3 pekan untuk mulai memahami struktur kalimat bahasa Arab, dari nol, satu bab sehari.", "ringkasan": "Setiap hari aktif ada satu bab: materi singkat berharakat, tes harian, lalu kuis latihan di akhir pekan. Semua dari ponsel.", "biaya": 0, "buka": true, "angkatan": "Angkatan 1", "mulai": "2027-01-11", "tutupDaftar": "2027-01-09", "selesai": "2027-01-30", "toleransi": "2027-02-06", "jamRilis": "05.00", "kuota": 120, "batasLulus": 70, "kesempatan": 3, "pengajar": "Tim Pengajar Halaqah Belajar", "jabatanPengajar": "Pengajar", "bioPengajar": "", "kontakWa": "", "benefit": [["Bertahap", "Satu bab sehari, cukup 15 menit. Materi berikutnya terbuka setelah tes bab sebelumnya dikerjakan."], ["Langsung praktik", "Setiap bab ditutup tes singkat dengan pembahasan, dan kuis latihan untuk muraja'ah."], ["Terukur", "Nilai, peringkat seangkatan, dan sertifikat ber-QR yang bisa dicek keasliannya."]], "untuk": ["Pemula yang belum pernah belajar nahwu", "Penghafal Al-Qur'an yang ingin memahami susunan kalimat", "Orang tua yang ingin mendampingi anak belajar bahasa Arab", "Siapa pun yang sibuk dan hanya punya waktu singkat setiap hari"], "faq": [["Apakah kelas ini gratis?", "Ya, kelas ini tidak dipungut biaya. Pengelola bisa mengubahnya di menu admin."], ["Berapa lama waktu belajar setiap hari?", "Sekitar 15 menit untuk membaca materi dan mengerjakan tes harian."], ["Bagaimana jika saya tertinggal?", "Masih ada masa toleransi satu pekan setelah masa belajar selesai untuk menuntaskan tes."], ["Apa syarat lulus?", "Mengerjakan semua tes harian dan ujian akhir dengan nilai akhir minimal 70."], ["Apakah perlu bisa membaca huruf Arab?", "Ya, minimal bisa membaca huruf Arab berharakat."]]}$json$::jsonb);
insert into public.ko_kunci (bab, no, kunci) values (1,1,0),(1,2,1),(1,3,2),(2,1,0),(2,2,1),(2,3,1),(3,1,1),(3,2,0),(3,3,0),(4,1,1),(4,2,2),(4,3,1),(5,1,1),(5,2,0),(5,3,1),(6,1,1),(6,2,1),(6,3,1),(7,1,1),(7,2,0),(7,3,2),(8,1,0),(8,2,1),(8,3,0),(9,1,1),(9,2,2),(9,3,0),(10,1,1),(10,2,1),(10,3,1),(11,1,1),(11,2,1),(11,3,1),(12,1,2),(12,2,0),(12,3,2);

-- ===== 20261213000011_kelas_materi.sql =====
-- Kelas online: materi dan soal disimpan di database dan diatur admin (bukan lagi tertulis di halaman).
-- Isi awal diganti dari kelas bahasa Arab menjadi contoh kelas "Adab Menuntut Ilmu".

create table public.ko_bab (
  no smallint primary key check (no >= 1),
  judul text not null check (length(trim(judul)) between 1 and 150),
  judul_ar text not null default '',
  isi text not null default '',
  audio text not null default ''
);
alter table public.ko_bab enable row level security;

-- Soal disimpan bersama kuncinya di ko_kunci; tabel ini tetap tertutup bagi peserta.
alter table public.ko_kunci add column teks text not null default '', add column pilihan text[] not null default '{}';

-- Jumlah bab kini mengikuti daftar bab
create or replace function public.ko_jumlah_bab() returns int
language sql stable security definer set search_path = '' as $$
  select coalesce(max(no), 0)::int from public.ko_bab
$$;

-- Info kelas untuk pengunjung kini memuat silabus (judul bab saja)
create or replace function public.ko_status() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'atur', public.ko_atur(),
    'bab', public.ko_jumlah_bab(),
    'silabus', coalesce((select jsonb_agg(jsonb_build_object('no', no, 'judul', judul, 'judul_ar', judul_ar) order by no) from public.ko_bab), '[]'::jsonb),
    'terisi', (select count(*) from public.ko_peserta where angkatan = public.ko_atur() ->> 'angkatan'),
    'ulasan', coalesce((select jsonb_agg(jsonb_build_object('nama', p.nama, 'kota', p.kota, 'rating', u.rating, 'teks', u.teks) order by u.created_at desc)
                 from public.ko_ulasan u join public.ko_peserta p on p.id = u.peserta_id where u.tampil), '[]'::jsonb))
$$;

-- Materi dan soal untuk peserta, tanpa kunci jawaban
create function public.ko_materi() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.ko_wajib_peserta();
  return coalesce((select jsonb_agg(jsonb_build_object('no', b.no, 'judul', b.judul, 'judul_ar', b.judul_ar, 'isi', b.isi, 'audio', b.audio,
      'soal', coalesce((select jsonb_agg(jsonb_build_object('no', k.no, 'teks', k.teks, 'pilihan', to_jsonb(k.pilihan)) order by k.no)
                        from public.ko_kunci k where k.bab = b.no), '[]'::jsonb)) order by b.no)
    from public.ko_bab b), '[]'::jsonb);
end $$;

-- ===== admin: kelola materi dan soal =====
create function public.ko_admin_materi() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('no', b.no, 'judul', b.judul, 'judul_ar', b.judul_ar, 'isi', b.isi, 'audio', b.audio,
      'soal', coalesce((select jsonb_agg(jsonb_build_object('no', k.no, 'teks', k.teks, 'pilihan', to_jsonb(k.pilihan), 'kunci', k.kunci) order by k.no)
                        from public.ko_kunci k where k.bab = b.no), '[]'::jsonb)) order by b.no)
    from public.ko_bab b), '[]'::jsonb);
end $$;

-- no kosong = tambah bab baru di akhir
create function public.ko_admin_bab_simpan(no int, judul text, judul_ar text, isi text, audio text) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := ko_admin_bab_simpan.no;
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  if n is null then n := public.ko_jumlah_bab() + 1; end if;
  if n < 1 or n > public.ko_jumlah_bab() + 1 then raise exception 'BAB_TIDAK_ADA'; end if;
  insert into public.ko_bab as b (no, judul, judul_ar, isi, audio)
  values (n, trim(judul), coalesce(trim(judul_ar), ''), coalesce(isi, ''), coalesce(trim(audio), ''))
  on conflict on constraint ko_bab_pkey do update set judul = excluded.judul, judul_ar = excluded.judul_ar, isi = excluded.isi, audio = excluded.audio;
  return n;
end $$;

-- Hanya bab terakhir yang boleh dihapus agar urutan bab tidak berlubang
create function public.ko_admin_bab_hapus(no int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  if ko_admin_bab_hapus.no <> public.ko_jumlah_bab() then raise exception 'HANYA_BAB_TERAKHIR'; end if;
  delete from public.ko_kunci k where k.bab = ko_admin_bab_hapus.no;
  delete from public.ko_tes t where t.bab = ko_admin_bab_hapus.no;
  delete from public.ko_bab b where b.no = ko_admin_bab_hapus.no;
end $$;

-- no kosong = tambah soal baru di akhir bab
create function public.ko_admin_soal_simpan(bab int, no int, teks text, pilihan text[], kunci int) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := ko_admin_soal_simpan.no; jml int;
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  if not exists (select 1 from public.ko_bab b where b.no = ko_admin_soal_simpan.bab) then raise exception 'BAB_TIDAK_ADA'; end if;
  if length(trim(coalesce(teks, ''))) = 0 then raise exception 'SOAL_KOSONG'; end if;
  select array_agg(trim(x)) into pilihan from unnest(pilihan) x where length(trim(x)) > 0;
  jml := coalesce(array_length(pilihan, 1), 0);
  if jml < 2 then raise exception 'PILIHAN_KURANG'; end if;
  if kunci < 0 or kunci >= jml then raise exception 'KUNCI_TIDAK_SAH'; end if;
  if n is null then select coalesce(max(k.no), 0) + 1 into n from public.ko_kunci k where k.bab = ko_admin_soal_simpan.bab; end if;
  insert into public.ko_kunci as k (bab, no, kunci, teks, pilihan) values (ko_admin_soal_simpan.bab, n, kunci, trim(teks), pilihan)
  on conflict on constraint ko_kunci_pkey do update set kunci = excluded.kunci, teks = excluded.teks, pilihan = excluded.pilihan;
  return n;
end $$;

create function public.ko_admin_soal_hapus(bab int, no int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
  delete from public.ko_kunci k where k.bab = ko_admin_soal_hapus.bab and k.no = ko_admin_soal_hapus.no;
  -- geser nomor soal sesudahnya lewat nilai negatif agar kunci utama tidak bentrok
  update public.ko_kunci k set no = -(k.no - 1) where k.bab = ko_admin_soal_hapus.bab and k.no > ko_admin_soal_hapus.no;
  update public.ko_kunci k set no = -k.no where k.bab = ko_admin_soal_hapus.bab and k.no < 0;
end $$;

-- Tes harian menolak bab yang belum punya soal (sebelumnya jatuh ke JAWABAN_TIDAK_LENGKAP)
create or replace function public.ko_kirim_tes(bab int, jawaban int[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); k int[]; benar int := 0; v int; i int;
begin
  if bab < 1 or bab > public.ko_jumlah_bab() then raise exception 'BAB_TIDAK_ADA'; end if;
  if bab > 1 and not exists (select 1 from public.ko_tes t where t.peserta_id = p.id and t.bab = ko_kirim_tes.bab - 1) then
    raise exception 'BAB_BELUM_TERBUKA'; end if;
  if (select count(*) from public.ko_tes t where t.peserta_id = p.id and t.bab = ko_kirim_tes.bab)
     >= coalesce((public.ko_atur() ->> 'kesempatan')::int, 3) then raise exception 'KESEMPATAN_HABIS'; end if;
  select array_agg(kunci order by no) into k from public.ko_kunci where ko_kunci.bab = ko_kirim_tes.bab;
  if k is null then raise exception 'BAB_BELUM_ADA_SOAL'; end if;
  if coalesce(array_length(jawaban, 1), 0) <> array_length(k, 1) then raise exception 'JAWABAN_TIDAK_LENGKAP'; end if;
  for i in 1 .. array_length(k, 1) loop if jawaban[i] = k[i] then benar := benar + 1; end if; end loop;
  v := round(benar * 100.0 / array_length(k, 1));
  insert into public.ko_tes (peserta_id, bab, nilai) values (p.id, ko_kirim_tes.bab, v);
  return jsonb_build_object('nilai', v, 'benar', benar, 'kunci', to_jsonb(k));
end $$;

-- Kode sertifikat kini berawalan FB (Fawaid Ad-Durus Al-Islami)
-- soal: [[bab, no], ...] satu soal dari setiap bab
create or replace function public.ko_kirim_ujian(soal jsonb, jawaban int[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); a jsonb := public.ko_atur(); nb int := public.ko_jumlah_bab();
  k int[] := '{}'; benar int := 0; v int; i int; kk int; n record; kode text;
begin
  if (select count(distinct t.bab) from public.ko_tes t where t.peserta_id = p.id) < nb then raise exception 'TES_BELUM_LENGKAP'; end if;
  if (select count(*) from public.ko_ujian u where u.peserta_id = p.id) >= 2 then raise exception 'KESEMPATAN_HABIS'; end if;
  if jsonb_typeof(soal) <> 'array' or jsonb_array_length(soal) <> nb or coalesce(array_length(jawaban, 1), 0) <> nb
     or (select count(distinct (x ->> 0)::int) from jsonb_array_elements(soal) x where (x ->> 0)::int between 1 and nb) <> nb then
    raise exception 'SOAL_TIDAK_SAH'; end if;
  for i in 1 .. nb loop
    select kunci into kk from public.ko_kunci where bab = (soal -> (i - 1) ->> 0)::int and no = (soal -> (i - 1) ->> 1)::int;
    if kk is null then raise exception 'SOAL_TIDAK_SAH'; end if;
    k := k || kk;
    if jawaban[i] = kk then benar := benar + 1; end if;
  end loop;
  v := round(benar * 100.0 / nb);
  insert into public.ko_ujian (peserta_id, nilai) values (p.id, v);
  select * into n from public.ko_nilai(p.id);
  if n.akhir >= coalesce((a ->> 'batasLulus')::int, 70) then
    select s.kode into kode from public.ko_sertifikat s where s.peserta_id = p.id;
    if kode is null then
      kode := 'FB-' || coalesce(a ->> 'kode', 'KLS') || '-' || upper(substr(md5(gen_random_uuid()::text), 1, 6));
      insert into public.ko_sertifikat (kode, peserta_id, nama, kelas, angkatan, nilai)
      values (kode, p.id, p.nama_sert, a ->> 'nama', p.angkatan, n.akhir);
    else
      update public.ko_sertifikat set nilai = greatest(nilai, n.akhir) where peserta_id = p.id;
    end if;
  end if;
  return jsonb_build_object('nilai', v, 'benar', benar, 'kunci', to_jsonb(k), 'akhir', n.akhir, 'sertifikat', kode);
end $$;

revoke execute on function
  public.ko_materi(), public.ko_admin_materi(), public.ko_admin_bab_simpan(int, text, text, text, text), public.ko_admin_bab_hapus(int),
  public.ko_admin_soal_simpan(int, int, text, text[], int), public.ko_admin_soal_hapus(int, int)
from public, anon;
grant execute on function
  public.ko_materi(), public.ko_admin_materi(), public.ko_admin_bab_simpan(int, text, text, text, text), public.ko_admin_bab_hapus(int),
  public.ko_admin_soal_simpan(int, int, text, text[], int), public.ko_admin_soal_hapus(int, int)
to authenticated;

-- ===== isi awal: contoh kelas "Adab Menuntut Ilmu" (ganti dari panel admin) =====
delete from public.ko_kunci;
update public.ko_pengaturan set data = data || $json${
  "kode": "ADB",
  "nama": "Adab Menuntut Ilmu",
  "judulArab": "",
  "tagline": "Kelas online singkat tentang niat, keutamaan, dan adab dalam menuntut ilmu syar'i. Satu bab sehari, langsung dari ponsel.",
  "ringkasan": "Setiap hari aktif ada satu bab: materi ringkas, tes harian dengan pembahasan, lalu kuis latihan untuk mengulang. Semua dari ponsel.",
  "babPerPekan": 2,
  "pengajar": "Ustadz Fawaid Ad-Durus Al-Islami",
  "benefit": [["Bertahap", "Satu bab sehari, cukup 15 menit. Bab berikutnya terbuka setelah tes bab sebelumnya dikerjakan."], ["Langsung diuji", "Setiap bab ditutup tes singkat dengan pembahasan, dan kuis latihan untuk mengulang."], ["Terukur", "Nilai, peringkat seangkatan, dan sertifikat ber-QR yang bisa dicek keasliannya."]],
  "untuk": ["Kaum muslimin yang baru mulai menghadiri kajian", "Penuntut ilmu yang ingin meluruskan niat dan adabnya", "Orang tua yang ingin mendampingi anak belajar agama", "Siapa pun yang sibuk dan hanya punya waktu singkat setiap hari"],
  "faq": [["Apakah kelas ini gratis?", "Ya, kelas ini tidak dipungut biaya."], ["Berapa lama waktu belajar setiap hari?", "Sekitar 15 menit untuk membaca materi dan mengerjakan tes harian."], ["Bagaimana jika saya tertinggal?", "Masih ada masa toleransi setelah masa belajar selesai untuk menuntaskan tes."], ["Apa syarat lulus?", "Mengerjakan semua tes harian dan ujian akhir dengan nilai akhir minimal 70."], ["Apakah perlu bisa bahasa Arab?", "Tidak. Seluruh materi berbahasa Indonesia. Dalil ditulis dalam bahasa Arab beserta terjemahannya."]]
}$json$::jsonb where id = 1;

insert into public.ko_bab (no, judul, judul_ar, isi) values
(1, 'Ikhlas dalam menuntut ilmu', 'الإِخْلَاصُ', $t$Amal apa pun, termasuk menuntut ilmu, bernilai di sisi Allah bila diniatkan untuk mencari wajah-Nya.
Rasulullah ﷺ bersabda:
إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ
"Sesungguhnya amal itu tergantung niatnya." (HR. Bukhari dan Muslim)
Tanda niat yang lurus:
- Belajar untuk mengamalkan dan menghilangkan kebodohan dari diri sendiri
- Tidak belajar demi pujian, kedudukan, atau berdebat
- Terus memperbaiki niat setiap kali hendak belajar$t$),
(2, 'Keutamaan ilmu', 'فَضْلُ العِلْمِ', $t$Menuntut ilmu syar'i adalah jalan yang dimudahkan menuju surga.
Rasulullah ﷺ bersabda:
مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقًا إِلَى الْجَنَّةِ
"Barang siapa menempuh suatu jalan untuk mencari ilmu, Allah mudahkan baginya jalan menuju surga." (HR. Muslim)
Di antara keutamaan ilmu:
- Menjadi sebab dimudahkannya jalan ke surga
- Membuat seseorang beribadah di atas petunjuk
- Pahalanya terus mengalir ketika ilmu itu diajarkan$t$),
(3, 'Adab kepada guru', 'أَدَبُ الطَّالِبِ مَعَ شَيْخِهِ', $t$Ilmu diambil dari guru, maka adab kepada guru termasuk bagian dari menuntut ilmu.
Adab yang perlu dijaga:
- Memuliakan guru dan mendoakan kebaikan untuknya
- Mendengarkan dengan saksama dan tidak memotong pembicaraan
- Bertanya dengan sopan pada waktu yang tepat
- Hadir tepat waktu dan berpakaian rapi
- Mencatat faidah agar tidak lupa$t$),
(4, 'Mengamalkan dan menyampaikan ilmu', 'العَمَلُ بِالعِلْمِ وَتَبْلِيغُهُ', $t$Buah ilmu adalah amal. Ilmu yang tidak diamalkan akan menjadi hujjah atas pemiliknya.
Setelah mengamalkan, sampaikan ilmu kepada orang lain sesuai kemampuan. Rasulullah ﷺ bersabda:
بَلِّغُوا عَنِّي وَلَوْ آيَةً
"Sampaikanlah dariku walau hanya satu ayat." (HR. Bukhari)
Langkah sederhana:
- Amalkan dulu apa yang sudah dipelajari
- Sampaikan kepada keluarga dan orang terdekat
- Sampaikan hanya yang sudah jelas ilmunya$t$);

insert into public.ko_kunci (bab, no, teks, pilihan, kunci) values
(1, 1, 'Agar amal bernilai di sisi Allah, menuntut ilmu harus diniatkan untuk…', array['Mencari wajah Allah', 'Mendapat pujian', 'Menang berdebat'], 0),
(1, 2, 'Hadits "Sesungguhnya amal itu tergantung niatnya" diriwayatkan oleh…', array['Abu Dawud saja', 'Bukhari dan Muslim', 'Tirmidzi saja'], 1),
(1, 3, 'Manakah yang termasuk tanda niat yang lurus?', array['Belajar demi kedudukan', 'Belajar untuk mengamalkan', 'Belajar agar disebut alim'], 1),
(2, 1, 'Orang yang menempuh jalan untuk mencari ilmu akan dimudahkan jalannya menuju…', array['Kekayaan', 'Surga', 'Jabatan'], 1),
(2, 2, 'Hadits tentang jalan menuju surga bagi penuntut ilmu diriwayatkan oleh…', array['Muslim', 'Ibnu Majah saja', 'Nasa''i saja'], 0),
(2, 3, 'Pahala ilmu terus mengalir ketika ilmu itu…', array['Disimpan sendiri', 'Diajarkan', 'Dilupakan'], 1),
(3, 1, 'Sikap yang benar ketika guru sedang menjelaskan adalah…', array['Memotong pembicaraan', 'Mendengarkan dengan saksama', 'Bermain ponsel'], 1),
(3, 2, 'Mencatat faidah ketika belajar bermanfaat agar…', array['Tidak lupa', 'Terlihat sibuk', 'Cepat pulang'], 0),
(3, 3, 'Manakah yang termasuk adab kepada guru?', array['Datang terlambat', 'Mendoakan kebaikan untuknya', 'Bertanya dengan suara keras'], 1),
(4, 1, 'Buah dari ilmu adalah…', array['Amal', 'Pujian', 'Harta'], 0),
(4, 2, 'Hadits "Sampaikanlah dariku walau hanya satu ayat" diriwayatkan oleh…', array['Bukhari', 'Ahmad saja', 'Darimi saja'], 0),
(4, 3, 'Ilmu yang disampaikan kepada orang lain hendaknya…', array['Yang belum jelas', 'Yang sudah jelas ilmunya', 'Yang sedang ramai dibicarakan'], 1);

-- ===== 20261214000012_kelas_mapel.sql =====
-- Kelas online versi mata pelajaran:
-- mata pelajaran -> sesi (PDF atau video YouTube) -> soal refleksi buatan Claude -> jawaban dikoreksi Claude -> rapor.
-- Semua murid yang terdaftar boleh mengakses semua mata pelajaran. Ta'awun biaya operasional dengan target per bulan.

-- ===== peserta: asal masjid hanya data pendaftaran =====
alter table public.ko_peserta add column masjid text not null default '';

drop function public.ko_daftar(text, text, text, text, text);
create function public.ko_daftar(nama text, nama_sert text, jk text, wa text, kota text, masjid text) returns void
language plpgsql security definer set search_path = '' as $$
declare a jsonb := public.ko_atur(); e text;
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;
  if exists (select 1 from public.ko_peserta where id = auth.uid()) then return; end if;
  if not coalesce((a ->> 'buka')::boolean, false) then raise exception 'PENDAFTARAN_DITUTUP'; end if;
  select email into e from auth.users where id = auth.uid();
  insert into public.ko_peserta (id, nama, nama_sert, jk, wa, kota, email, angkatan, masjid)
  values (auth.uid(), trim(nama), coalesce(nullif(trim(nama_sert), ''), trim(nama)), jk,
          regexp_replace(coalesce(wa, ''), '\D', '', 'g'), coalesce(trim(kota), ''), e,
          coalesce(a ->> 'angkatan', ''), left(coalesce(trim(masjid), ''), 150));
end $$;

-- ===== mata pelajaran dan sesi =====
create table public.ko_mapel (
  id uuid primary key default gen_random_uuid(),
  nama text not null check (length(trim(nama)) between 1 and 100),
  deskripsi text not null default '',
  urutan int not null default 0,
  created_at timestamptz not null default now()
);

create table public.ko_sesi (
  id uuid primary key default gen_random_uuid(),
  mapel_id uuid not null references public.ko_mapel (id) on delete cascade,
  urutan int not null default 0,
  judul text not null check (length(trim(judul)) between 1 and 200),
  youtube text not null default '',
  pdf text not null default '',          -- path di bucket penyimpanan 'kelas'
  ringkasan text not null default '',    -- poin materi; wajib untuk sesi video karena Claude tidak menonton video
  terbit boolean not null default false,
  created_at timestamptz not null default now()
);
create index on public.ko_sesi (mapel_id, urutan);

-- Soal refleksi. Kolom panduan (poin penilaian) hanya untuk admin dan server koreksi.
create table public.ko_refleksi (
  sesi_id uuid not null references public.ko_sesi (id) on delete cascade,
  no smallint not null,
  pertanyaan text not null check (length(trim(pertanyaan)) > 0),
  panduan text not null default '',
  primary key (sesi_id, no)
);

create table public.ko_jawaban (
  id uuid primary key default gen_random_uuid(),
  peserta_id uuid not null references public.ko_peserta (id) on delete cascade,
  sesi_id uuid not null references public.ko_sesi (id) on delete cascade,
  jawaban jsonb not null,                -- ["jawaban soal 1", "jawaban soal 2", ...]
  status text not null default 'menunggu' check (status in ('menunggu', 'dinilai', 'gagal')),
  nilai smallint check (nilai between 0 and 100),
  umpan_balik jsonb,                     -- {"per_soal":[{"no":1,"nilai":80,"komentar":"..."}],"ringkasan":"..."}
  created_at timestamptz not null default now(),
  dinilai_at timestamptz,
  unique (peserta_id, sesi_id)
);

alter table public.ko_mapel enable row level security;
alter table public.ko_sesi enable row level security;
alter table public.ko_refleksi enable row level security;
alter table public.ko_jawaban enable row level security;
create policy baca on public.ko_jawaban for select to authenticated using (peserta_id = auth.uid() or public.is_admin());
grant select on public.ko_jawaban to authenticated;

-- ===== ta'awun biaya operasional =====
create table public.ko_taawun (
  id uuid primary key default gen_random_uuid(),
  nama text not null check (length(trim(nama)) between 1 and 100),
  nominal int not null check (nominal between 1000 and 100000000),
  catatan text not null default '',
  bulan date not null,                   -- tanggal 1 bulan transfer (WIB)
  status text not null default 'menunggu' check (status in ('menunggu', 'diterima', 'ditolak')),
  created_at timestamptz not null default now()
);
alter table public.ko_taawun enable row level security;

create function public.ko_bulan_ini() returns date
language sql stable set search_path = '' as $$
  select date_trunc('month', now() at time zone 'Asia/Jakarta')::date
$$;

create function public.ko_taawun_status() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a jsonb := public.ko_atur(); target int := coalesce((a ->> 'targetTaawun')::int, 500000); masuk int; penuh boolean;
begin
  select coalesce(sum(nominal), 0) into masuk from public.ko_taawun where bulan = public.ko_bulan_ini() and status = 'diterima';
  penuh := masuk >= target;
  return jsonb_build_object('target', target, 'terkumpul', masuk, 'terpenuhi', penuh, 'bulan', public.ko_bulan_ini(),
    'rekening', case when penuh then null else a -> 'rekening' end);
end $$;

-- Konfirmasi transfer dari siapa saja (tanpa login). Admin memverifikasi.
create function public.ko_taawun_konfirmasi(nama text, nominal int, catatan text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (public.ko_taawun_status() ->> 'terpenuhi')::boolean then raise exception 'TAAWUN_TERPENUHI'; end if;
  if (select count(*) from public.ko_taawun where status = 'menunggu') >= 200 then raise exception 'TERLALU_BANYAK'; end if;
  insert into public.ko_taawun (nama, nominal, catatan, bulan)
  values (trim(nama), nominal, left(coalesce(trim(catatan), ''), 300), public.ko_bulan_ini());
end $$;

-- ===== info untuk pengunjung =====
create or replace function public.ko_status() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'atur', public.ko_atur() - 'rekening',
    'mapel', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'nama', m.nama, 'deskripsi', m.deskripsi,
                 'sesi', (select count(*) from public.ko_sesi s where s.mapel_id = m.id and s.terbit)) order by m.urutan, m.nama)
               from public.ko_mapel m), '[]'::jsonb),
    'masjid', coalesce((select jsonb_agg(nama order by nama) from public.masjid), '[]'::jsonb),
    'murid', (select count(*) from public.ko_peserta),
    'taawun', public.ko_taawun_status(),
    'ulasan', coalesce((select jsonb_agg(jsonb_build_object('nama', p.nama, 'kota', p.kota, 'rating', u.rating, 'teks', u.teks) order by u.created_at desc)
                 from public.ko_ulasan u join public.ko_peserta p on p.id = u.peserta_id where u.tampil), '[]'::jsonb))
$$;

-- ===== murid =====
-- Daftar sesi terbit per mata pelajaran beserta status jawaban murid
create function public.ko_belajar() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'nama', m.nama, 'deskripsi', m.deskripsi,
      'sesi', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'judul', s.judul, 'youtube', s.youtube <> '', 'pdf', s.pdf <> '',
                 'status', j.status, 'nilai', j.nilai) order by s.urutan, s.created_at)
               from public.ko_sesi s left join public.ko_jawaban j on j.sesi_id = s.id and j.peserta_id = p.id
               where s.mapel_id = m.id and s.terbit), '[]'::jsonb)) order by m.urutan, m.nama)
    from public.ko_mapel m), '[]'::jsonb);
end $$;

-- Isi satu sesi: materi, soal (tanpa panduan), dan jawaban murid bila sudah ada
create function public.ko_sesi_buka(sesi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); s public.ko_sesi;
begin
  select * into s from public.ko_sesi where id = sesi and terbit;
  if s.id is null then raise exception 'SESI_TIDAK_ADA'; end if;
  return jsonb_build_object('id', s.id, 'judul', s.judul, 'youtube', s.youtube, 'pdf', s.pdf, 'ringkasan', s.ringkasan,
    'mapel', (select nama from public.ko_mapel where id = s.mapel_id), 'mapel_id', s.mapel_id,
    'soal', coalesce((select jsonb_agg(jsonb_build_object('no', r.no, 'pertanyaan', r.pertanyaan) order by r.no)
                      from public.ko_refleksi r where r.sesi_id = s.id), '[]'::jsonb),
    'jawaban', (select jsonb_build_object('id', j.id, 'jawaban', j.jawaban, 'status', j.status, 'nilai', j.nilai, 'umpan_balik', j.umpan_balik)
                from public.ko_jawaban j where j.sesi_id = s.id and j.peserta_id = p.id));
end $$;

-- Menyimpan jawaban (sekali per sesi). Nilai diisi server koreksi, bukan oleh murid.
create function public.ko_kirim_refleksi(sesi uuid, jawaban jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta(); n int; j public.ko_jawaban;
begin
  if not exists (select 1 from public.ko_sesi where id = sesi and terbit) then raise exception 'SESI_TIDAK_ADA'; end if;
  select count(*) into n from public.ko_refleksi where sesi_id = sesi;
  if n = 0 then raise exception 'SESI_BELUM_ADA_SOAL'; end if;
  if jsonb_typeof(jawaban) <> 'array' or jsonb_array_length(jawaban) <> n
     or exists (select 1 from jsonb_array_elements(jawaban) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) = 0) then
    raise exception 'JAWABAN_TIDAK_LENGKAP'; end if;
  if exists (select 1 from jsonb_array_elements_text(jawaban) x where length(x) > 4000) then raise exception 'JAWABAN_TERLALU_PANJANG'; end if;
  select * into j from public.ko_jawaban where peserta_id = p.id and sesi_id = sesi;
  if j.id is not null then
    if j.status = 'dinilai' then raise exception 'SUDAH_DIKIRIM'; end if;
    update public.ko_jawaban set jawaban = ko_kirim_refleksi.jawaban, status = 'menunggu', created_at = now() where id = j.id;
    return j.id;
  end if;
  insert into public.ko_jawaban (peserta_id, sesi_id, jawaban) values (p.id, sesi, ko_kirim_refleksi.jawaban) returning id into j.id;
  return j.id;
end $$;

-- Rapor murid: rata-rata nilai per mata pelajaran
create function public.ko_rapor_peserta(p uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('mapel', m.nama, 'mapel_id', m.id,
      'sesi', (select count(*) from public.ko_sesi s where s.mapel_id = m.id and s.terbit),
      'dikerjakan', (select count(*) from public.ko_jawaban j join public.ko_sesi s on s.id = j.sesi_id where j.peserta_id = p and s.mapel_id = m.id and j.status = 'dinilai'),
      'rata', (select round(avg(j.nilai)) from public.ko_jawaban j join public.ko_sesi s on s.id = j.sesi_id where j.peserta_id = p and s.mapel_id = m.id and j.status = 'dinilai'))
    order by m.urutan, m.nama), '[]'::jsonb)
  from public.ko_mapel m
$$;

create function public.ko_rapor() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p public.ko_peserta := public.ko_wajib_peserta();
begin
  return public.ko_rapor_peserta(p.id);
end $$;

-- ===== admin =====
create function public.ko_wajib_admin() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'BUKAN_ADMIN'; end if;
end $$;

create function public.ko_admin_mapel_simpan(id uuid, nama text, deskripsi text, urutan int) returns uuid
language plpgsql security definer set search_path = '' as $$
declare r uuid := ko_admin_mapel_simpan.id;
begin
  perform public.ko_wajib_admin();
  if r is null then
    insert into public.ko_mapel (nama, deskripsi, urutan) values (trim(nama), coalesce(trim(deskripsi), ''), coalesce(urutan, 0)) returning ko_mapel.id into r;
  else
    update public.ko_mapel m set nama = trim(ko_admin_mapel_simpan.nama), deskripsi = coalesce(trim(ko_admin_mapel_simpan.deskripsi), ''),
      urutan = coalesce(ko_admin_mapel_simpan.urutan, 0) where m.id = r;
  end if;
  return r;
end $$;

create function public.ko_admin_mapel_hapus(id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  if exists (select 1 from public.ko_sesi s where s.mapel_id = ko_admin_mapel_hapus.id) then raise exception 'MAPEL_MASIH_ADA_SESI'; end if;
  delete from public.ko_mapel m where m.id = ko_admin_mapel_hapus.id;
end $$;

create function public.ko_admin_sesi_simpan(id uuid, mapel uuid, urutan int, judul text, youtube text, pdf text, ringkasan text, terbit boolean) returns uuid
language plpgsql security definer set search_path = '' as $$
declare r uuid := ko_admin_sesi_simpan.id;
begin
  perform public.ko_wajib_admin();
  if coalesce(trim(youtube), '') <> '' and trim(youtube) !~* '^https://(www\.|m\.)?(youtube\.com|youtu\.be)/' then raise exception 'YOUTUBE_TIDAK_SAH'; end if;
  if terbit and r is not null and not exists (select 1 from public.ko_refleksi f where f.sesi_id = r) then raise exception 'SESI_BELUM_ADA_SOAL'; end if;
  if r is null then
    insert into public.ko_sesi (mapel_id, urutan, judul, youtube, pdf, ringkasan, terbit)
    values (mapel, coalesce(urutan, 0), trim(judul), coalesce(trim(youtube), ''), coalesce(pdf, ''), coalesce(ringkasan, ''), false)
    returning ko_sesi.id into r;
  else
    update public.ko_sesi s set mapel_id = mapel, urutan = coalesce(ko_admin_sesi_simpan.urutan, 0), judul = trim(ko_admin_sesi_simpan.judul),
      youtube = coalesce(trim(ko_admin_sesi_simpan.youtube), ''), pdf = coalesce(ko_admin_sesi_simpan.pdf, ''),
      ringkasan = coalesce(ko_admin_sesi_simpan.ringkasan, ''), terbit = coalesce(ko_admin_sesi_simpan.terbit, false)
    where s.id = r;
  end if;
  return r;
end $$;

create function public.ko_admin_sesi_hapus(id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  delete from public.ko_sesi s where s.id = ko_admin_sesi_hapus.id;
end $$;

-- soal: [{"pertanyaan":"...","panduan":"..."}, ...] menggantikan soal lama sesi itu
create function public.ko_admin_refleksi_simpan(sesi uuid, soal jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  if jsonb_typeof(soal) <> 'array' or jsonb_array_length(soal) > 10 then raise exception 'SOAL_TIDAK_SAH'; end if;
  if exists (select 1 from public.ko_jawaban j where j.sesi_id = sesi) then raise exception 'SUDAH_ADA_JAWABAN'; end if;
  delete from public.ko_refleksi r where r.sesi_id = sesi;
  insert into public.ko_refleksi (sesi_id, no, pertanyaan, panduan)
  select sesi, row_number() over (order by i), trim(x ->> 'pertanyaan'), coalesce(trim(x ->> 'panduan'), '')
  from jsonb_array_elements(soal) with ordinality as t(x, i)
  where length(trim(coalesce(x ->> 'pertanyaan', ''))) > 0
  ;
  if not exists (select 1 from public.ko_refleksi r where r.sesi_id = sesi) then
    update public.ko_sesi set terbit = false where id = sesi;
  end if;
end $$;

-- Semua mata pelajaran, sesi, dan soal lengkap dengan panduan
create function public.ko_admin_kurikulum() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'nama', m.nama, 'deskripsi', m.deskripsi, 'urutan', m.urutan,
      'sesi', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'urutan', s.urutan, 'judul', s.judul, 'youtube', s.youtube, 'pdf', s.pdf,
                 'ringkasan', s.ringkasan, 'terbit', s.terbit,
                 'jawaban', (select count(*) from public.ko_jawaban j where j.sesi_id = s.id),
                 'soal', coalesce((select jsonb_agg(jsonb_build_object('no', r.no, 'pertanyaan', r.pertanyaan, 'panduan', r.panduan) order by r.no)
                                   from public.ko_refleksi r where r.sesi_id = s.id), '[]'::jsonb)) order by s.urutan, s.created_at)
               from public.ko_sesi s where s.mapel_id = m.id), '[]'::jsonb)) order by m.urutan, m.nama)
    from public.ko_mapel m), '[]'::jsonb);
end $$;

-- Rapor semua murid
create function public.ko_admin_rapor() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'nama', x.nama, 'jk', x.jk, 'wa', x.wa, 'kota', x.kota, 'masjid', x.masjid,
      'email', x.email, 'rapor', public.ko_rapor_peserta(x.id)) order by x.nama)
    from public.ko_peserta x), '[]'::jsonb);
end $$;

-- Jawaban yang menunggu atau gagal dikoreksi, untuk dikoreksi ulang
create function public.ko_admin_jawaban(status text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', j.id, 'nama', p.nama, 'sesi', s.judul, 'mapel', m.nama, 'status', j.status,
      'nilai', j.nilai, 'created_at', j.created_at) order by j.created_at desc)
    from public.ko_jawaban j join public.ko_peserta p on p.id = j.peserta_id join public.ko_sesi s on s.id = j.sesi_id join public.ko_mapel m on m.id = s.mapel_id
    where j.status = ko_admin_jawaban.status), '[]'::jsonb);
end $$;

create function public.ko_admin_jawaban_reset(id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  delete from public.ko_jawaban j where j.id = ko_admin_jawaban_reset.id;
end $$;

create function public.ko_admin_taawun() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  return jsonb_build_object('status', public.ko_taawun_status(), 'rekening', public.ko_atur() -> 'rekening',
    'daftar', coalesce((select jsonb_agg(to_jsonb(t) order by t.created_at desc) from public.ko_taawun t
                        where t.bulan >= (public.ko_bulan_ini() - interval '2 months')), '[]'::jsonb));
end $$;

create function public.ko_admin_taawun_tandai(id uuid, status text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  if status not in ('menunggu', 'diterima', 'ditolak') then raise exception 'STATUS_TIDAK_SAH'; end if;
  update public.ko_taawun t set status = ko_admin_taawun_tandai.status where t.id = ko_admin_taawun_tandai.id;
end $$;

-- Pencatatan langsung oleh admin (misalnya transfer yang dilihat di mutasi rekening)
create function public.ko_admin_taawun_catat(nama text, nominal int, catatan text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.ko_wajib_admin();
  insert into public.ko_taawun (nama, nominal, catatan, bulan, status)
  values (trim(nama), nominal, coalesce(trim(catatan), ''), public.ko_bulan_ini(), 'diterima');
end $$;

-- ===== hak akses =====
revoke execute on function public.ko_bulan_ini(), public.ko_taawun_status(), public.ko_rapor_peserta(uuid), public.ko_wajib_admin()
  from public, anon, authenticated;
grant execute on function public.ko_taawun_konfirmasi(text, int, text) to anon, authenticated;
revoke execute on function
  public.ko_daftar(text, text, text, text, text, text), public.ko_belajar(), public.ko_sesi_buka(uuid), public.ko_kirim_refleksi(uuid, jsonb),
  public.ko_rapor(), public.ko_admin_mapel_simpan(uuid, text, text, int), public.ko_admin_mapel_hapus(uuid),
  public.ko_admin_sesi_simpan(uuid, uuid, int, text, text, text, text, boolean), public.ko_admin_sesi_hapus(uuid),
  public.ko_admin_refleksi_simpan(uuid, jsonb), public.ko_admin_kurikulum(), public.ko_admin_rapor(), public.ko_admin_jawaban(text),
  public.ko_admin_jawaban_reset(uuid), public.ko_admin_taawun(), public.ko_admin_taawun_tandai(uuid, text), public.ko_admin_taawun_catat(text, int, text)
from public, anon;
grant execute on function
  public.ko_daftar(text, text, text, text, text, text), public.ko_belajar(), public.ko_sesi_buka(uuid), public.ko_kirim_refleksi(uuid, jsonb),
  public.ko_rapor(), public.ko_admin_mapel_simpan(uuid, text, text, int), public.ko_admin_mapel_hapus(uuid),
  public.ko_admin_sesi_simpan(uuid, uuid, int, text, text, text, text, boolean), public.ko_admin_sesi_hapus(uuid),
  public.ko_admin_refleksi_simpan(uuid, jsonb), public.ko_admin_kurikulum(), public.ko_admin_rapor(), public.ko_admin_jawaban(text),
  public.ko_admin_jawaban_reset(uuid), public.ko_admin_taawun(), public.ko_admin_taawun_tandai(uuid, text), public.ko_admin_taawun_catat(text, int, text)
to authenticated;
-- Server koreksi memakai service role (melewati RLS) untuk membaca panduan dan menyimpan nilai.
grant select on public.ko_refleksi, public.ko_sesi, public.ko_mapel to service_role;
grant select, update on public.ko_jawaban to service_role;
grant select on public.ko_peserta to service_role;

-- ===== isi awal =====
update public.ko_pengaturan set data = data || $json${
  "nama": "Kelas Online Fawaid Ad-Durus Al-Islami",
  "tagline": "Belajar aqidah, adab, tafsir, tajwid, dan fiqh dari materi kajian. Setiap sesi ditutup soal refleksi yang langsung dikoreksi, dan nilainya masuk ke rapor.",
  "targetTaawun": 500000,
  "rekening": {"bank": "", "nomor": "", "atasNama": ""},
  "faq": [["Apakah kelas ini gratis?", "Ya, kelas ini gratis dan semua mata pelajaran terbuka untuk setiap murid yang terdaftar."], ["Bagaimana soal refleksi dinilai?", "Jawaban dikoreksi otomatis oleh Claude (AI) berdasarkan poin-poin materi yang disiapkan pengajar, lalu nilainya masuk ke rapor. Pengajar tetap bisa memeriksa dan mengoreksi ulang."], ["Apakah harus mengikuti urutan?", "Tidak. Murid boleh memilih mata pelajaran dan sesi mana saja."], ["Untuk apa ta'awun?", "Ta'awun dipakai untuk biaya operasional website, termasuk layanan AI untuk koreksi soal. Begitu kebutuhan bulan berjalan terpenuhi, ta'awun ditutup sampai bulan berikutnya."]]
}$json$::jsonb where id = 1;

insert into public.ko_mapel (nama, urutan) values
  ('Aqidah', 1), ('Ushul Tsalatsah', 2), ('Kitab Tauhid', 3), ('Manhaj', 4), ('Adab Penuntut Ilmu', 5),
  ('Adab Harian Muslim', 6), ('Tafsir', 7), ('Tajwid', 8), ('Fiqh', 9);

-- ===== 20261214000013_kelas_penyimpanan.sql =====
-- Penyimpanan PDF materi kelas online (hanya di Supabase; dilewati oleh uji lokal).
-- Berkas disimpan sebagai <sesi_id>/<nama>.pdf. Semua murid terdaftar boleh membaca, hanya admin yang mengunggah.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('kelas', 'kelas', false, 20971520, array['application/pdf'])
on conflict (id) do nothing;

create policy kelas_pdf_baca on storage.objects for select to authenticated
  using (bucket_id = 'kelas' and (public.is_admin() or exists (select 1 from public.ko_peserta p where p.id = auth.uid())));

create policy kelas_pdf_admin_tambah on storage.objects for insert to authenticated
  with check (bucket_id = 'kelas' and public.is_admin());

create policy kelas_pdf_admin_ubah on storage.objects for update to authenticated
  using (bucket_id = 'kelas' and public.is_admin());

create policy kelas_pdf_admin_hapus on storage.objects for delete to authenticated
  using (bucket_id = 'kelas' and public.is_admin());
