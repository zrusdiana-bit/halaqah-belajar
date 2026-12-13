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
