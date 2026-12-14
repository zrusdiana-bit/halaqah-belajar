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
