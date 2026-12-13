-- Kelas online: pendaftaran, materi dari database, penilaian di server, ujian, sertifikat, hak akses
create view ko_kunci_uji as select * from public.ko_kunci;
create view ko_sertifikat_uji as select * from public.ko_sertifikat;
grant select on ko_kunci_uji, ko_sertifikat_uji to anon, authenticated;
create function kunci_bab(b int) returns int[] language sql security definer as $$ select array_agg(kunci order by no) from public.ko_kunci where bab = b $$;
grant execute on function kunci_bab(int) to authenticated;

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000c1', 'c1@contoh.id', '{"aplikasi":"kelas_online"}'),
  ('00000000-0000-0000-0000-0000000000c2', 'c2@contoh.id', '{"aplikasi":"kelas_online"}');
select uji.cek('akun kelas online tidak membuat profil halaqah',
  not exists (select 1 from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'));

-- pengunjung
set role anon;
select set_config('request.jwt.claims', '', true);
select uji.cek('pengunjung melihat info kelas dan silabus', (ko_status() -> 'atur' ->> 'kode') = 'ADB' and (ko_status() ->> 'bab')::int = 4
  and (ko_status() -> 'silabus' -> 0 ->> 'judul') = 'Ikhlas dalam menuntut ilmu' and not (ko_status() -> 'silabus' -> 0 ? 'isi'));
select uji.harus_gagal('pengunjung tidak bisa membaca kunci', $q$select * from ko_kunci$q$, 'permission denied');
select uji.harus_gagal('pengunjung tidak bisa membaca materi', $q$select ko_materi()$q$, 'permission denied');
select uji.harus_gagal('pengunjung tidak bisa mengirim tes', $q$select ko_kirim_tes(1, array[0,1,2])$q$, 'permission denied');
reset role;

-- peserta C1
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1"}', true);
select uji.harus_gagal('belum terdaftar ditolak', $q$select ko_kirim_tes(1, array[0,1,2])$q$, 'BELUM_TERDAFTAR');
select uji.harus_gagal('belum terdaftar tidak bisa membaca materi', $q$select ko_materi()$q$, 'BELUM_TERDAFTAR');
select ko_daftar('Abdullah', '', 'L', '+62 812-3456-7890', 'Bandung');
select uji.cek('terdaftar, nama sertifikat terisi, WA dirapikan',
  (select nama_sert = 'Abdullah' and wa = '6281234567890' from ko_peserta));
select ko_daftar('Lain', '', 'L', '0812', 'X');
select uji.cek('daftar dua kali tidak menggandakan', uji.jumlah('select * from ko_peserta') = 1);
select uji.cek('materi peserta memuat soal tanpa kunci', jsonb_array_length(ko_materi()) = 4
  and jsonb_array_length(ko_materi() -> 0 -> 'soal') = 3 and not (ko_materi() -> 0 -> 'soal' -> 0 ? 'kunci')
  and (ko_materi() -> 0 -> 'soal' -> 0 -> 'pilihan' ->> 0) = 'Mencari wajah Allah');
select uji.harus_gagal('kunci tetap tertutup bagi peserta', $q$select * from ko_kunci$q$, 'permission denied');
select uji.harus_gagal('peserta tidak bisa mengubah materi', $q$select ko_admin_bab_simpan(1, 'x', '', '', '')$q$, 'BUKAN_ADMIN');
select uji.cek('kunci latihan kosong sebelum tes', ko_kunci_latihan() = '{}'::jsonb);
select uji.harus_gagal('bab 2 belum terbuka', $q$select ko_kirim_tes(2, array[0,0,0])$q$, 'BAB_BELUM_TERBUKA');
select uji.harus_gagal('jawaban kurang ditolak', $q$select ko_kirim_tes(1, array[0])$q$, 'JAWABAN_TIDAK_LENGKAP');
select uji.cek('jawaban benar semua bernilai 100', (ko_kirim_tes(1, kunci_bab(1)) ->> 'nilai')::int = 100);
select uji.cek('dua benar bernilai 67', (ko_kirim_tes(1, (kunci_bab(1))[1:2] || ((kunci_bab(1))[3] + 1)) ->> 'nilai')::int = 67);
select ko_kirim_tes(1, array[9,9,9]);
select uji.harus_gagal('kesempatan keempat ditolak', $q$select ko_kirim_tes(1, array[0,1,2])$q$, 'KESEMPATAN_HABIS');
select uji.cek('kunci latihan hanya bab yang sudah dites', ko_kunci_latihan() = jsonb_build_object('1', to_jsonb(kunci_bab(1))));
select uji.cek('riwayat dan nilai terbaik', (ko_saya() -> 'tes' -> '1') = '[100, 67, 0]'::jsonb and (ko_saya() -> 'nilai' ->> 'selesai')::int = 1);
select uji.harus_gagal('ujian sebelum semua tes ditolak',
  $q$select ko_kirim_ujian('[[1,1],[2,1],[3,1],[4,1]]', array[0,0,0,0])$q$, 'TES_BELUM_LENGKAP');
select ko_kirim_tes(b, kunci_bab(b)) from generate_series(2, 4) b;
select uji.harus_gagal('soal ujian ganda ditolak', $q$select ko_kirim_ujian('[[1,1],[1,2],[3,1],[4,1]]', array[0,0,0,0])$q$, 'SOAL_TIDAK_SAH');
select uji.cek('ujian benar semua menerbitkan sertifikat FB',
  (select (r ->> 'nilai')::int = 100 and (r ->> 'akhir')::int = 100 and r ->> 'sertifikat' like 'FB-ADB-%'
   from (select ko_kirim_ujian('[[1,1],[2,1],[3,1],[4,1]]', (select array_agg(kunci order by bab) from ko_kunci_uji where no = 1)) r) x));
select uji.cek('kuis dibatasi 1500 dan menyimpan rekor', ko_kuis_simpan(99999) = 1500 and ko_kuis_simpan(10) = 1500);
select ko_ulasan_kirim(5, 'Bermanfaat');
select uji.harus_gagal('bukan admin tidak bisa melihat semua peserta', $q$select ko_admin_peserta()$q$, 'BUKAN_ADMIN');
select uji.harus_gagal('bukan admin tidak bisa mengubah pengaturan', $q$select ko_admin_atur('{"buka":false}')$q$, 'BUKAN_ADMIN');
reset role;

-- peserta C2 tidak bisa melihat data C1
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c2"}', true);
select ko_daftar('Bilal', 'Bilal bin Rabah', 'L', '081100000000', 'Depok');
select uji.cek('C2 hanya melihat dirinya', uji.jumlah('select * from ko_peserta') = 1 and uji.jumlah('select * from ko_tes') = 0);
select uji.cek('peringkat memuat teman seangkatan', uji.jumlah('select * from ko_peringkat()') = 2
  and (select nilai from ko_peringkat() where nama = 'Abdullah') = 100);
select uji.harus_gagal('C2 belum lulus tidak bisa mengulas', $q$select ko_ulasan_kirim(5, 'x')$q$, 'BELUM_LULUS');
select uji.cek('ulasan belum tampil sebelum disetujui', jsonb_array_length(ko_status() -> 'ulasan') = 0);
reset role;

-- admin halaqah
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000ad"}', true);
select uji.cek('admin melihat semua peserta', jsonb_array_length(ko_admin_peserta()) = 2);
select uji.cek('admin melihat kunci', (ko_admin_materi() -> 0 -> 'soal' -> 0 ->> 'kunci')::int = 0);
select uji.cek('admin menambah bab di akhir', ko_admin_bab_simpan(null, 'Bab baru', '', 'Isi', '') = 5);
select uji.harus_gagal('bab tanpa nomor berurutan ditolak', $q$select ko_admin_bab_simpan(9, 'x', '', '', '')$q$, 'BAB_TIDAK_ADA');
select uji.cek('admin menambah soal', ko_admin_soal_simpan(5, null, 'Soal A', array['Ya', ' ', 'Tidak'], 1) = 1
  and ko_admin_soal_simpan(5, null, 'Soal B', array['x', 'y'], 0) = 2 and ko_admin_soal_simpan(5, null, 'Soal C', array['x', 'y'], 0) = 3);
select uji.cek('pilihan kosong dibuang', (select pilihan from ko_kunci_uji where bab = 5 and no = 1) = array['Ya', 'Tidak']);
select uji.harus_gagal('kunci di luar pilihan ditolak', $q$select ko_admin_soal_simpan(5, null, 'x', array['a','b'], 2)$q$, 'KUNCI_TIDAK_SAH');
select uji.harus_gagal('pilihan kurang ditolak', $q$select ko_admin_soal_simpan(5, null, 'x', array['a'], 0)$q$, 'PILIHAN_KURANG');
select ko_admin_soal_hapus(5, 1);
select uji.cek('nomor soal digeser setelah hapus', (select array_agg(teks order by no) from ko_kunci_uji where bab = 5) = array['Soal B', 'Soal C']
  and (select array_agg(no order by no) from ko_kunci_uji where bab = 5) = array[1, 2]::smallint[]);
select uji.harus_gagal('hanya bab terakhir yang bisa dihapus', $q$select ko_admin_bab_hapus(2)$q$, 'HANYA_BAB_TERAKHIR');
select ko_admin_bab_hapus(5);
select uji.cek('bab terakhir terhapus beserta soalnya', (ko_status() ->> 'bab')::int = 4 and uji.jumlah('select * from ko_kunci_uji where bab = 5') = 0);
select ko_admin_bab_simpan(5, 'Tanpa soal', '', '', '');
reset role;
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1"}', true);
select uji.harus_gagal('bab tanpa soal ditolak dengan pesan jelas', $q$select ko_kirim_tes(5, array[0])$q$, 'BAB_BELUM_ADA_SOAL');
reset role;
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000ad"}', true);
select ko_admin_bab_hapus(5);
select ko_admin_ulasan('00000000-0000-0000-0000-0000000000c1', true);
select ko_admin_atur('{"buka":false}');
select uji.cek('pengaturan lain tetap utuh', (ko_status() -> 'atur' ->> 'nama') = 'Adab Menuntut Ilmu' and (ko_status() -> 'atur' ->> 'buka') = 'false');
reset role;

set role anon;
select set_config('request.jwt.claims', '', true);
select uji.cek('ulasan yang disetujui tampil', (ko_status() -> 'ulasan' -> 0 ->> 'nama') = 'Abdullah');
select uji.cek('sertifikat bisa dicek siapa saja',
  (ko_cek_sertifikat(lower((select kode from ko_sertifikat_uji))) ->> 'nama') = 'Abdullah');
select uji.cek('kode palsu tidak dikenali', ko_cek_sertifikat('FB-PALSU') is null);
reset role;
