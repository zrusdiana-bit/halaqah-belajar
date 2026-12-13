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
