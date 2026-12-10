-- Data uji: admin, murid A (halaqah 1), murid B (halaqah 2)
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000ad', 'ustadz@contoh.id', '{"nama_lengkap":"Ustadz"}'),
  ('00000000-0000-0000-0000-00000000000a', 'a@contoh.id', '{"nama_lengkap":"Ahmad"}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@contoh.id', '{"nama_lengkap":"Bilal"}');
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-0000000000ad';

insert into public.masjid (id, nama) values
  ('10000000-0000-0000-0000-000000000001', 'Masjid Al-Ikhlas'),
  ('10000000-0000-0000-0000-000000000002', 'Masjid At-Taqwa');
insert into public.halaqah (id, masjid_id, nama, kode) values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Tahsin Pemula', 'AB3K7M'),
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', 'Kajian Fiqih', 'ZZ9Q2P');
insert into public.anggota_halaqah (halaqah_id, murid_id) values
  ('20000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000a'),
  ('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000b');
insert into public.jadwal (halaqah_id, hari, jam_mulai, jam_selesai, tema) values
  ('20000000-0000-0000-0000-000000000001', 4, '18:30', '19:30', 'Tahsin'),
  ('20000000-0000-0000-0000-000000000002', 0, '08:00', '09:30', 'Fiqih');
insert into public.materi (id, halaqah_id, judul, tanggal) values
  ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'Makharijul Huruf', '2026-12-01'),
  ('30000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'Thaharah', '2026-12-01');
insert into public.soal_set (id, materi_id, judul, dibuka_pada, ditutup_pada) values
  ('40000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'Latihan 1', now() - interval '1 day', now() + interval '1 day');
insert into public.soal (id, soal_set_id, urutan, pertanyaan, pilihan, kunci) values
  ('50000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000001', 1, 'Huruf halq ada berapa?', array['4','5','6','7'], 2),
  ('50000000-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000001', 2, 'Makhraj ba?', array['Bibir','Lidah'], 0),
  ('50000000-0000-0000-0000-000000000003', '40000000-0000-0000-0000-000000000001', 3, 'Makhraj kha?', array['Ujung tenggorokan','Pangkal tenggorokan','Tengah tenggorokan'], 0),
  ('50000000-0000-0000-0000-000000000004', '40000000-0000-0000-0000-000000000001', 4, 'Jumlah huruf hijaiyah?', array['28','29','30'], 1);
insert into public.murajaah (murid_id, tanggal, surat, ayat_dari, ayat_sampai, jenis, penilaian) values
  ('00000000-0000-0000-0000-00000000000a', '2026-12-01', 78, 1, 10, 'ziyadah', 'lancar'),
  ('00000000-0000-0000-0000-00000000000b', '2026-12-01', 1, 1, 7, 'murajaah', 'lancar');
