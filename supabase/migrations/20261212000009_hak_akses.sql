-- Proyek Supabase baru tidak otomatis memberi hak tabel kepada pengguna yang login.
-- Beri hak secara eksplisit; Row Level Security tetap membatasi baris yang boleh disentuh.
grant usage on schema public to authenticated;

grant select, insert, update, delete on
  public.profiles, public.masjid, public.halaqah, public.anggota_halaqah,
  public.jadwal, public.pengumuman, public.materi, public.soal_set, public.soal,
  public.jawaban, public.murajaah
to authenticated;
grant select on public.quran_ayat, public.soal_murid, public.kunci_murid to authenticated;

grant execute on function
  public.is_admin(), public.is_anggota(uuid), public.buat_kode_halaqah(),
  public.gabung_halaqah(text), public.kirim_jawaban(uuid, jsonb)
to authenticated;

-- Pengunjung tanpa login tetap tanpa akses
revoke all on all tables in schema public from anon;
