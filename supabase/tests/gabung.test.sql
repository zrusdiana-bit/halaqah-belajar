set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a"}', true);

select uji.cek('kode dengan huruf kecil dan spasi tetap dikenali',
  (select nama from gabung_halaqah(' zz9 q2p ')) = 'Kajian Fiqih');
select uji.cek('A kini anggota halaqah 2', uji.jumlah('select * from anggota_halaqah') = 2);
select uji.cek('mengembalikan nama masjid', (select masjid from gabung_halaqah('ZZ9Q2P')) = 'Masjid At-Taqwa');
select uji.cek('bergabung dua kali tidak menggandakan', uji.jumlah('select * from anggota_halaqah') = 2);
select uji.harus_gagal('kode salah ditolak', $q$select gabung_halaqah('XXXXXX')$q$, 'KODE_TIDAK_DITEMUKAN');
select uji.harus_gagal('kode kosong ditolak', $q$select gabung_halaqah('')$q$, 'KODE_TIDAK_DITEMUKAN');

reset role;
set role anon;
select set_config('request.jwt.claims', '', true);
select uji.harus_gagal('pengunjung tanpa login tidak bisa bergabung', $q$select gabung_halaqah('AB3K7M')$q$, 'permission denied');
reset role;
