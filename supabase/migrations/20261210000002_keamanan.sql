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
