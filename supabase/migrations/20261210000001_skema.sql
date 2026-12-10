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
