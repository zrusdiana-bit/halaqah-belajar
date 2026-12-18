-- Kelas online: mata pelajaran, sesi, soal refleksi, koreksi (service role), rapor, ta'awun
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000d1', 'd1@contoh.id', '{"aplikasi":"kelas_online"}'),
  ('00000000-0000-0000-0000-0000000000d2', 'd2@contoh.id', '{"aplikasi":"kelas_online"}');
select set_config('uji.aqidah', (select id::text from public.ko_mapel where nama = 'Aqidah'), false);
select set_config('uji.fiqh', (select id::text from public.ko_mapel where nama = 'Fiqh'), false);

-- pengunjung
set role anon;
select set_config('request.jwt.claims', '', true);
select uji.cek('sembilan mata pelajaran tampil berurutan', jsonb_array_length(ko_status() -> 'mapel') = 9
  and (ko_status() -> 'mapel' -> 0 ->> 'nama') = 'Aqidah' and (ko_status() -> 'mapel' -> 8 ->> 'nama') = 'Fiqh');
select uji.cek('daftar masjid untuk formulir pendaftaran', (ko_status() -> 'masjid') = '["Masjid Al-Ikhlas", "Masjid At-Taqwa"]'::jsonb);
select uji.cek('rekening tidak bocor lewat atur', not (ko_status() -> 'atur' ? 'rekening'));
select uji.cek('ta''awun awal belum terpenuhi', (ko_status() -> 'taawun' ->> 'target')::int = 500000
  and (ko_status() -> 'taawun' ->> 'terkumpul')::int = 0 and (ko_status() -> 'taawun' ->> 'terpenuhi')::boolean = false
  and (ko_status() -> 'taawun') ? 'rekening');
select ko_taawun_konfirmasi('Hamba Allah', 100000, 'transfer BSI');
select uji.cek('konfirmasi belum dihitung sebelum diverifikasi', (ko_status() -> 'taawun' ->> 'terkumpul')::int = 0);
select uji.harus_gagal('nominal terlalu kecil ditolak', $q$select ko_taawun_konfirmasi('x', 10, '')$q$, 'check');
select uji.harus_gagal('pengunjung tidak bisa membaca daftar ta''awun', $q$select * from ko_taawun$q$, 'permission denied');
select uji.harus_gagal('pengunjung tidak bisa belajar', $q$select ko_belajar()$q$, 'permission denied');
reset role;

-- admin menyiapkan sesi
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000ad"}', true);
select set_config('uji.s1', ko_admin_sesi_simpan(null, current_setting('uji.aqidah')::uuid, 1, 'Makna tauhid',
  'https://www.youtube.com/watch?v=abc', '', 'Tauhid adalah mengesakan Allah dalam ibadah.', true)::text, false);
select uji.cek('sesi baru selalu tersimpan sebagai draf', (select not (s ->> 'terbit')::boolean
  from jsonb_array_elements(ko_admin_kurikulum() -> 0 -> 'sesi') s));
select uji.harus_gagal('sesi tanpa soal tidak bisa diterbitkan',
  $q$select ko_admin_sesi_simpan(current_setting('uji.s1')::uuid, current_setting('uji.aqidah')::uuid, 1, 'Makna tauhid', '', '', '', true)$q$, 'SESI_BELUM_ADA_SOAL');
select uji.harus_gagal('tautan selain YouTube ditolak',
  $q$select ko_admin_sesi_simpan(null, current_setting('uji.aqidah')::uuid, 2, 'x', 'https://evil.example/v', '', '', false)$q$, 'YOUTUBE_TIDAK_SAH');
select ko_admin_refleksi_simpan(current_setting('uji.s1')::uuid,
  '[{"pertanyaan":"Apa makna tauhid?","panduan":"mengesakan Allah"},{"pertanyaan":"  "},{"pertanyaan":"Sebutkan contohnya!","panduan":"doa hanya kepada Allah"}]');
select uji.cek('soal kosong dibuang dan nomor berurutan', (select jsonb_agg(x -> 'no') from jsonb_array_elements(ko_admin_kurikulum() -> 0 -> 'sesi' -> 0 -> 'soal') x) = '[1, 2]'::jsonb);
select ko_admin_sesi_simpan(current_setting('uji.s1')::uuid, current_setting('uji.aqidah')::uuid, 1, 'Makna tauhid',
  'https://www.youtube.com/watch?v=abc', '', 'Tauhid adalah mengesakan Allah dalam ibadah.', true);
select set_config('uji.s2', ko_admin_sesi_simpan(null, current_setting('uji.fiqh')::uuid, 1, 'Thaharah (draf)', '', '', '', false)::text, false);
select uji.cek('kurikulum admin memuat panduan', (ko_admin_kurikulum() -> 0 -> 'sesi' -> 0 -> 'soal' -> 0 ->> 'panduan') = 'mengesakan Allah');
select uji.harus_gagal('mapel yang masih punya sesi tidak bisa dihapus',
  $q$select ko_admin_mapel_hapus(current_setting('uji.aqidah')::uuid)$q$, 'MAPEL_MASIH_ADA_SESI');
reset role;

-- murid D1 dari masjid mana pun boleh belajar semua mapel
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d1"}', true);
select uji.harus_gagal('belum terdaftar ditolak', $q$select ko_belajar()$q$, 'BELUM_TERDAFTAR');
select ko_daftar('Umar', '', 'L', '0812 1111 2222', 'Bekasi', 'Masjid At-Taqwa');
select uji.cek('asal masjid tersimpan', (select masjid from ko_peserta) = 'Masjid At-Taqwa');
select uji.cek('murid melihat semua mapel, hanya sesi terbit', jsonb_array_length(ko_belajar()) = 9
  and jsonb_array_length(ko_belajar() -> 0 -> 'sesi') = 1 and jsonb_array_length(ko_belajar() -> 8 -> 'sesi') = 0);
select uji.cek('isi sesi tanpa panduan', (ko_sesi_buka(current_setting('uji.s1')::uuid) -> 'soal' -> 0 ->> 'pertanyaan') = 'Apa makna tauhid?'
  and not (ko_sesi_buka(current_setting('uji.s1')::uuid) -> 'soal' -> 0 ? 'panduan'));
select uji.harus_gagal('murid tidak bisa membaca tabel soal', $q$select * from ko_refleksi$q$, 'permission denied');
select uji.harus_gagal('sesi draf tertutup', $q$select ko_sesi_buka(current_setting('uji.s2')::uuid)$q$, 'SESI_TIDAK_ADA');
select uji.harus_gagal('jawaban kurang ditolak', $q$select ko_kirim_refleksi(current_setting('uji.s1')::uuid, '["satu"]')$q$, 'JAWABAN_TIDAK_LENGKAP');
select uji.harus_gagal('jawaban kosong ditolak', $q$select ko_kirim_refleksi(current_setting('uji.s1')::uuid, '["satu", " "]')$q$, 'JAWABAN_TIDAK_LENGKAP');
select set_config('uji.j1', ko_kirim_refleksi(current_setting('uji.s1')::uuid, '["Mengesakan Allah", "Berdoa hanya kepada Allah"]')::text, false);
select uji.cek('kirim ulang saat menunggu tidak menggandakan',
  ko_kirim_refleksi(current_setting('uji.s1')::uuid, '["Mengesakan Allah dalam ibadah", "Berdoa hanya kepada Allah"]')::text = current_setting('uji.j1')
  and uji.jumlah('select * from ko_jawaban') = 1);
select uji.harus_gagal('murid tidak bisa menilai sendiri', $q$update ko_jawaban set nilai = 100$q$, 'permission denied');
select uji.harus_gagal('murid bukan admin', $q$select ko_admin_rapor()$q$, 'BUKAN_ADMIN');
reset role;

-- server koreksi (service role) menyimpan nilai
set role service_role;
select uji.cek('server membaca panduan', (select count(*) from public.ko_refleksi where panduan <> '') = 2);
update public.ko_jawaban set status = 'dinilai', nilai = 85, dinilai_at = now(),
  umpan_balik = '{"per_soal":[{"no":1,"nilai":90,"komentar":"Baik"},{"no":2,"nilai":80,"komentar":"Cukup"}],"ringkasan":"Bagus"}'
where id = current_setting('uji.j1')::uuid;
reset role;

set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d1"}', true);
select uji.cek('nilai masuk rapor', (select (r ->> 'rata')::int = 85 and (r ->> 'dikerjakan')::int = 1 from jsonb_array_elements(ko_rapor()) r where r ->> 'mapel' = 'Aqidah'));
select uji.cek('umpan balik terlihat murid', (ko_sesi_buka(current_setting('uji.s1')::uuid) -> 'jawaban' -> 'umpan_balik' ->> 'ringkasan') = 'Bagus');
select uji.harus_gagal('jawaban yang sudah dinilai tidak bisa dikirim ulang',
  $q$select ko_kirim_refleksi(current_setting('uji.s1')::uuid, '["a", "b"]')$q$, 'SUDAH_DIKIRIM');
reset role;

-- murid D2 tidak melihat jawaban D1
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d2"}', true);
select ko_daftar('Zaid', '', 'L', '081388889999', 'Bogor', 'Lainnya: Masjid Kampus');
select uji.cek('D2 tidak melihat jawaban orang lain', uji.jumlah('select * from ko_jawaban') = 0
  and (ko_sesi_buka(current_setting('uji.s1')::uuid) -> 'jawaban') = 'null'::jsonb);
reset role;

-- admin: rapor, soal terkunci setelah ada jawaban, ta'awun
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000ad"}', true);
select uji.cek('rapor admin memuat semua murid', jsonb_array_length(ko_admin_rapor()) = 2);
select uji.harus_gagal('soal tidak bisa diganti setelah ada jawaban',
  $q$select ko_admin_refleksi_simpan(current_setting('uji.s1')::uuid, '[{"pertanyaan":"baru"}]')$q$, 'SUDAH_ADA_JAWABAN');
select ko_admin_taawun_tandai((ko_admin_taawun() -> 'daftar' -> 0 ->> 'id')::uuid, 'diterima');
select uji.cek('ta''awun terverifikasi terhitung', (ko_admin_taawun() -> 'status' ->> 'terkumpul')::int = 100000);
select ko_admin_taawun_catat('Fulan', 400000, 'mutasi rekening');
reset role;

set role anon;
select set_config('request.jwt.claims', '', true);
select uji.cek('target tercapai: ta''awun ditutup dan rekening disembunyikan',
  (ko_status() -> 'taawun' ->> 'terpenuhi')::boolean and (ko_status() -> 'taawun' -> 'rekening') = 'null'::jsonb);
select uji.harus_gagal('konfirmasi ditolak setelah terpenuhi', $q$select ko_taawun_konfirmasi('x', 50000, '')$q$, 'TAAWUN_TERPENUHI');
reset role;

-- bulan berikutnya ta'awun dibuka lagi
update public.ko_taawun set bulan = (public.ko_bulan_ini() - interval '1 month')::date;
set role anon;
select uji.cek('bulan baru ta''awun terbuka lagi', not (ko_status() -> 'taawun' ->> 'terpenuhi')::boolean);
reset role;
