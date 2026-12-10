set role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a"}', true);
insert into murajaah (murid_id, tanggal, surat, ayat_dari, ayat_sampai, jenis, penilaian)
  values ('00000000-0000-0000-0000-00000000000a', '2026-12-10', 2, 1, 286, 'ziyadah', 'lancar');
select uji.cek('rentang sah diterima', uji.jumlah('select * from murajaah') = 2);
select uji.harus_gagal('ayat melebihi jumlah ayat surah ditolak',
  $q$insert into murajaah (murid_id, tanggal, surat, ayat_dari, ayat_sampai, jenis, penilaian) values ('00000000-0000-0000-0000-00000000000a', '2026-12-10', 1, 1, 8, 'ziyadah', 'lancar')$q$, 'AYAT_TIDAK_VALID');
select uji.harus_gagal('rentang terbalik ditolak',
  $q$insert into murajaah (murid_id, tanggal, surat, ayat_dari, ayat_sampai, jenis, penilaian) values ('00000000-0000-0000-0000-00000000000a', '2026-12-10', 1, 5, 2, 'ziyadah', 'lancar')$q$, 'AYAT_TIDAK_VALID');
select uji.harus_gagal('perubahan ke rentang salah juga ditolak',
  $q$update murajaah set ayat_sampai = 300 where surat = 2$q$, 'AYAT_TIDAK_VALID');
reset role;
