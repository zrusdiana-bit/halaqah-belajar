-- Set tambahan (sebagai postgres): 3 soal terbuka, 1 tertutup, 1 belum dibuka, 1 kosong
insert into soal_set (id, materi_id, judul, dibuka_pada, ditutup_pada) values
  ('40000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000001', 'Tiga soal', now() - interval '1 hour', now() + interval '1 hour'),
  ('40000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000001', 'Tertutup', now() - interval '2 day', now() - interval '1 day'),
  ('40000000-0000-0000-0000-000000000004', '30000000-0000-0000-0000-000000000001', 'Nanti', now() + interval '1 day', now() + interval '2 day'),
  ('40000000-0000-0000-0000-000000000005', '30000000-0000-0000-0000-000000000001', 'Kosong', now() - interval '1 hour', now() + interval '1 hour');
insert into soal (id, soal_set_id, urutan, pertanyaan, pilihan, kunci) values
  ('60000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000002', 1, 'S1', array['a','b'], 1),
  ('60000000-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000002', 2, 'S2', array['a','b'], 1),
  ('60000000-0000-0000-0000-000000000003', '40000000-0000-0000-0000-000000000002', 3, 'S3', array['a','b'], 1),
  ('60000000-0000-0000-0000-000000000004', '40000000-0000-0000-0000-000000000003', 1, 'T1', array['a','b'], 0),
  ('60000000-0000-0000-0000-000000000005', '40000000-0000-0000-0000-000000000004', 1, 'N1', array['a','b'], 0);

set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a"}', true);

select uji.cek('A melihat 4 soal set terbuka tanpa kunci',
  uji.jumlah($q$select * from soal_murid where soal_set_id = '40000000-0000-0000-0000-000000000001'$q$) = 4);
select uji.harus_gagal('soal_murid tidak punya kolom kunci', 'select kunci from soal_murid', 'does not exist');
select uji.cek('soal yang belum dibuka tidak terlihat',
  uji.jumlah($q$select * from soal_murid where soal_set_id = '40000000-0000-0000-0000-000000000004'$q$) = 0);
select uji.cek('kunci set terbuka belum terlihat',
  uji.jumlah($q$select * from kunci_murid where soal_set_id = '40000000-0000-0000-0000-000000000001'$q$) = 0);
select uji.cek('kunci set tertutup terlihat',
  uji.jumlah($q$select * from kunci_murid where soal_set_id = '40000000-0000-0000-0000-000000000003'$q$) = 1);

select uji.cek('3 dari 4 benar = 75', (select skor from kirim_jawaban('40000000-0000-0000-0000-000000000001',
  '{"50000000-0000-0000-0000-000000000001":2,"50000000-0000-0000-0000-000000000002":0,"50000000-0000-0000-0000-000000000003":0,"50000000-0000-0000-0000-000000000004":0}')) = 75);
select uji.cek('nilai tersimpan', (select skor from jawaban where soal_set_id = '40000000-0000-0000-0000-000000000001') = 75);
select uji.harus_gagal('tidak bisa mengirim dua kali',
  $q$select kirim_jawaban('40000000-0000-0000-0000-000000000001', '{}')$q$, 'SUDAH_DIKERJAKAN');

select uji.cek('soal tidak dijawab dihitung salah: 1 dari 3 = 33',
  (select row(benar, total, skor)::text from kirim_jawaban('40000000-0000-0000-0000-000000000002',
    '{"60000000-0000-0000-0000-000000000001":1,"60000000-0000-0000-0000-000000000002":"x"}')) = '(1,3,33)');
select uji.harus_gagal('set tertutup ditolak',
  $q$select kirim_jawaban('40000000-0000-0000-0000-000000000003', '{}')$q$, 'SUDAH_DITUTUP');
select uji.harus_gagal('set belum dibuka ditolak',
  $q$select kirim_jawaban('40000000-0000-0000-0000-000000000004', '{}')$q$, 'BELUM_DIBUKA');
select uji.harus_gagal('set kosong ditolak',
  $q$select kirim_jawaban('40000000-0000-0000-0000-000000000005', '{}')$q$, 'SOAL_KOSONG');
select uji.harus_gagal('set yang tidak ada ditolak',
  $q$select kirim_jawaban('40000000-0000-0000-0000-0000000000ff', '{}')$q$, 'BUKAN_ANGGOTA');

-- Murid B bukan anggota halaqah 1
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b"}', true);
select uji.harus_gagal('bukan anggota ditolak',
  $q$select kirim_jawaban('40000000-0000-0000-0000-000000000001', '{}')$q$, 'BUKAN_ANGGOTA');
select uji.cek('B tidak melihat soal halaqah 1', uji.jumlah('select * from soal_murid') = 0);
select uji.cek('B tidak melihat nilai A', uji.jumlah('select * from jawaban') = 0);
reset role;
