-- Murid A
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a"}', true);

select uji.cek('A hanya melihat profilnya sendiri', uji.jumlah('select * from profiles') = 1);
select uji.cek('A tidak melihat murajaah B', uji.jumlah($q$select * from murajaah where murid_id = '00000000-0000-0000-0000-00000000000b'$q$) = 0);
select uji.cek('A melihat murajaahnya sendiri', uji.jumlah('select * from murajaah') = 1);
select uji.cek('A hanya melihat jadwal halaqah 1', uji.jumlah('select * from jadwal') = 1
  and (select halaqah_id from jadwal) = '20000000-0000-0000-0000-000000000001');
select uji.cek('A hanya melihat materi halaqah 1', uji.jumlah('select * from materi') = 1);
select uji.cek('A hanya melihat halaqahnya', uji.jumlah('select * from halaqah') = 1);
select uji.cek('A tidak bisa membaca tabel soal (kunci)', uji.jumlah('select kunci from soal') = 0);
select uji.cek('A tidak melihat jawaban orang lain', uji.jumlah('select * from jawaban') = 0);
select uji.harus_gagal('A tidak bisa menjadikan dirinya admin',
  $q$update profiles set role = 'admin' where id = '00000000-0000-0000-0000-00000000000a'$q$, 'PERAN_TIDAK_BOLEH_DIUBAH');
select uji.harus_gagal('A tidak bisa memasukkan diri ke halaqah 2 langsung',
  $q$insert into anggota_halaqah (halaqah_id, murid_id) values ('20000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-00000000000a')$q$, 'row-level security');
select uji.harus_gagal('A tidak bisa menulis nilai sendiri',
  $q$insert into jawaban (soal_set_id, murid_id, jawaban, benar, total, skor) values ('40000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-00000000000a','{}',4,4,100)$q$, 'row-level security');
select uji.harus_gagal('A tidak bisa mencatat murajaah atas nama B',
  $q$insert into murajaah (murid_id, tanggal, surat, ayat_dari, ayat_sampai, jenis, penilaian) values ('00000000-0000-0000-0000-00000000000b','2026-12-02',1,1,7,'murajaah','lancar')$q$, 'row-level security');

-- A memperbarui data dirinya sendiri, dan tidak bisa menandai murajaah "disimak"
update profiles set no_wa = '08123' where id = '00000000-0000-0000-0000-00000000000a';
select uji.cek('A bisa mengubah data dirinya', (select no_wa from profiles) = '08123');
update murajaah set disimak = true, catatan_ustadz = 'bagus';
select uji.cek('A tidak bisa menandai murajaah disimak', (select not disimak and catatan_ustadz is null from murajaah));

-- Pengunjung tanpa login
reset role;
set role anon;
select set_config('request.jwt.claims', '', true);
select uji.harus_gagal('Anon tidak melihat profil', 'select * from profiles', 'permission denied');
select uji.harus_gagal('Anon tidak melihat halaqah', 'select * from halaqah', 'permission denied');
select uji.harus_gagal('Anon tidak melihat masjid', 'select * from masjid', 'permission denied');
select uji.harus_gagal('Anon tidak melihat soal', 'select * from soal_murid', 'permission denied');

-- Admin
reset role;
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000ad"}', true);
select uji.cek('Admin melihat semua profil', uji.jumlah('select * from profiles') = 3);
select uji.cek('Admin melihat semua murajaah', uji.jumlah('select * from murajaah') = 2);
select uji.cek('Admin melihat semua soal', uji.jumlah('select * from soal') = 4);
update murajaah set disimak = true, catatan_ustadz = 'Masya Allah' where murid_id = '00000000-0000-0000-0000-00000000000a';
select uji.cek('Admin bisa menandai murajaah disimak',
  (select disimak from murajaah where murid_id = '00000000-0000-0000-0000-00000000000a'));
insert into masjid (nama) values ('Masjid Baru');
select uji.cek('Admin bisa menambah masjid', uji.jumlah('select * from masjid') = 3);
reset role;
