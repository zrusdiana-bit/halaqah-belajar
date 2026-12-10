select uji.cek('kode buatan sesuai pola', buat_kode_halaqah() ~ '^[A-HJKMNP-Z2-9]{6}$');
insert into halaqah (masjid_id, nama) values ('10000000-0000-0000-0000-000000000001', 'Tanpa kode');
select uji.cek('halaqah baru otomatis mendapat kode',
  (select kode from halaqah where nama = 'Tanpa kode') ~ '^[A-HJKMNP-Z2-9]{6}$');
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a"}', true);
select uji.harus_gagal('murid tidak bisa membuat halaqah',
  $q$insert into halaqah (masjid_id, nama) values ('10000000-0000-0000-0000-000000000001', 'X')$q$, 'row-level security');
reset role;
