# Panduan memasang Kelas Online

Kelas online menumpang pada website halaqah yang sudah berjalan. Database (Supabase) dan alamat webnya (Vercel) sama. Kelas online memakai logo dan warna Fawaid Ad-Durus Al-Islami dan bisa dibuka di **alamat-website-Anda/kelas**, misalnya `https://halaqah-belajar.vercel.app/kelas`.

Isinya:

- **9 mata pelajaran** (Aqidah, Ushul Tsalatsah, Kitab Tauhid, Manhaj, Adab Penuntut Ilmu, Adab Harian Muslim, Tafsir, Tajwid, Fiqh). Semua murid yang terdaftar boleh mempelajari semuanya. Asal jamaah masjid hanya dicatat saat pendaftaran.
- **Sesi pelajaran** berisi PDF materi dan/atau tautan kajian YouTube, ditambah ringkasan.
- **Soal refleksi** setiap sesi. Soal dibuat oleh Claude dari materi, diperiksa admin, lalu diterbitkan.
- **Koreksi otomatis** oleh Claude: nilai per soal, komentar, dan nilai sesi langsung masuk ke **rapor** murid.
- **Ta'awun** biaya operasional: halaman depan menampilkan nomor rekening dan tombol WhatsApp admin yang bertugas. Jika kebutuhan bulan ini sudah terpenuhi, admin cukup mencentang satu pilihan agar rekening disembunyikan.

## Langkah 1: Jalankan SQL

1. Buka **supabase.com**, lalu masuk ke proyek website halaqah.
2. Klik **SQL Editor**, lalu **New query**.
3. Jalankan file berikut **berurutan**, masing-masing satu kali (salin seluruh isi, tempel, klik **Run**). File yang sudah pernah dijalankan dilewati saja.
   - `supabase/migrations/20261213000010_kelas_online.sql` (Project Files: `pasang-kelas-online.sql`), sudah dijalankan
   - `supabase/migrations/20261213000011_kelas_materi.sql` (Project Files: `pasang-kelas-online-2-materi.sql`), sudah dijalankan
   - `supabase/migrations/20261214000012_kelas_mapel.sql` (Project Files: `pasang-kelas-online-3-mapel.sql`)
   - `supabase/migrations/20261214000013_kelas_penyimpanan.sql` (Project Files: `pasang-kelas-online-4-penyimpanan.sql`)
4. Pastikan setiap kali muncul **Success. No rows returned**.

## Langkah 2: Isi kunci di Vercel

Koreksi otomatis butuh dua kunci rahasia. Keduanya **hanya** diisi di Vercel, jangan dikirim lewat chat atau disimpan di GitHub.

1. **Kunci Claude API.** Langganan Claude Pro tidak bisa dipakai oleh website; website memakai Claude API yang dibayar sesuai pemakaian.
   - Buka **console.anthropic.com**, masuk atau buat akun, isi saldo di **Billing**.
   - Buka **API Keys → Create Key**, salin kuncinya (diawali `sk-ant-`).
2. **Kunci service role Supabase.** Di Supabase buka **Project Settings → API Keys**, salin kunci **service_role** (atau *secret key*).
3. Di **vercel.com** buka proyek `halaqah-belajar` → **Settings → Environment Variables**, lalu tambahkan:

| Nama | Isi |
| --- | --- |
| `ANTHROPIC_API_KEY` | kunci Claude API dari langkah 1 |
| `SUPABASE_SERVICE_ROLE_KEY` | kunci service role dari langkah 2 |
| `KELAS_MODEL` (boleh tidak diisi) | model Claude: `claude-haiku-5-5` (bawaan, paling hemat), `claude-sonnet-5-5`, atau `claude-opus-5-5` |

4. Buka tab **Deployments**, klik titik tiga pada deployment teratas, lalu **Redeploy** agar kunci terbaca.

Untuk Opus 5.5 dan Sonnet 5.5, *server-side fallback* aktif: jika model utama menolak memproses suatu permintaan, Anthropic otomatis mencoba model cadangan. Haiku tidak punya fallback.

## Langkah 3: Izinkan alamat /kelas untuk tautan email

Di Supabase, buka **Authentication → URL Configuration**. Di **Redirect URLs**, pastikan sudah ada `https://alamat-website-anda/**`.

## Langkah 4: Siapkan materi

1. Buka `alamat-website-anda/kelas`, klik **Masuk** dengan akun admin website halaqah.
2. Tab **Ta'awun**: isi bank, nomor rekening, atas nama, dan nomor WhatsApp admin ta'awun, lalu **Simpan**.
3. Tab **Materi**: buka mata pelajaran, isi **Tambah sesi**, lalu di sesi tersebut:
   - isi tautan YouTube dan/atau unggah PDF (maksimal 20 MB);
   - tulis **ringkasan materi**. Ini wajib untuk sesi video, karena Claude bisa membaca PDF tetapi tidak bisa menonton YouTube;
   - klik **Simpan sesi**;
   - pilih jumlah soal, klik **✦ Buat soal dengan Claude**, periksa dan sunting soal serta panduan koreksinya, lalu klik **Simpan soal**;
   - centang **Terbitkan untuk murid**, lalu **Simpan sesi**.
4. Coba daftar dengan email lain untuk melihat alur murid.

## Cara kerja

- **Akun:** murid mendaftar dengan email dan password lalu mengonfirmasi lewat email. Formulir pendaftaran menanyakan asal jamaah masjid (diambil dari data masjid di website halaqah, ditambah pilihan "Lainnya"). Data ini hanya untuk mengetahui dari mana murid tahu kelas ini.
- **Admin:** siapa pun yang berperan admin di website halaqah otomatis menjadi admin kelas online.
- **Soal dan panduan:** panduan koreksi (poin jawaban yang diharapkan) tidak pernah dikirim ke browser murid. Soal tidak bisa diganti setelah ada murid yang menjawab.
- **Koreksi:** setelah murid mengirim jawaban, server mengirim soal, panduan, ringkasan materi, dan jawaban ke Claude. Nilai tiap soal 0 sampai 100, nilai sesi adalah rata-ratanya. Jawaban yang sudah dinilai tidak bisa diubah.
- **Jika koreksi gagal** (misalnya saldo Claude habis), jawaban tetap tersimpan dengan status "gagal". Murid bisa menekan **Koreksi sekarang**, dan admin bisa memakai tab **Koreksi** untuk mengoreksi ulang atau menghapus jawaban agar murid mengerjakan ulang.
- **Rapor:** rata-rata nilai per mata pelajaran. Murid bisa mencetak atau menyimpan rapor sebagai PDF. Admin melihat rapor semua murid di tab **Rapor** dan bisa mengunduh CSV.
- **Ta'awun:** pengunjung melihat rekening lalu mengabari admin lewat WhatsApp (pesan pembuka sudah terisi). Bila kebutuhan bulan ini terpenuhi, centang **Kebutuhan bulan ini sudah terpenuhi** di tab Ta'awun; hapus centangnya di awal bulan berikutnya.
- **Data lama:** tabel bab, tes, ujian, dan sertifikat dari versi pertama tetap ada di database tetapi tidak dipakai lagi oleh halaman kelas.

## Perkiraan biaya Claude

Perkiraan untuk 100 murid aktif yang masing-masing mengerjakan 20 sesi per bulan (2.000 koreksi) ditambah pembuatan soal:

| Model | Perkiraan per bulan |
| --- | --- |
| Opus 5.5 | sekitar Rp1,5 juta |
| Sonnet 5.5 | sekitar Rp700 ribu |
| Haiku 5.5 (bawaan) | sekitar Rp40 ribu |

Biaya nyata bisa dipantau di **console.anthropic.com → Usage**, dan batas belanja bulanan bisa diatur di **Limits**.
