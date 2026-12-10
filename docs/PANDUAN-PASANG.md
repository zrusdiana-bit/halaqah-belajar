# Panduan Memasang Website Halaqah Belajar

Panduan ini untuk Ustadz. Semua layanan di bawah **gratis** dan tidak meminta kartu kredit. Perkiraan waktu: 30–45 menit, cukup sekali.

Yang akan dibuat:
1. **Supabase** untuk menyimpan data, akun murid, dan PDF materi.
2. **Vercel** untuk menayangkan website, mengambil kode dari GitHub.

---

## Langkah 1 — Buat proyek Supabase

1. Buka **supabase.com**, klik **Start your project**, lalu masuk dengan akun GitHub.
2. Klik **New project**.
   - **Name:** `halaqah-belajar`
   - **Database Password:** klik *Generate*, lalu simpan di tempat aman.
   - **Region:** pilih **Southeast Asia (Singapore)** agar cepat dari Indonesia.
   - Klik **Create new project** dan tunggu sekitar 2 menit.

## Langkah 2 — Pasang database

1. Di menu kiri Supabase, buka **SQL Editor**, lalu klik **New query**.
2. Buka berkas `supabase/pasang-sekaligus.sql` dari GitHub, salin **seluruh** isinya, lalu tempel di SQL Editor.
3. Klik **Run**. Harus muncul tulisan *Success. No rows returned*.

> Cukup dijalankan **sekali**. Kalau dijalankan dua kali akan muncul galat "already exists", dan itu tidak merusak apa pun.

## Langkah 3 — Atur login

Di menu kiri, buka **Authentication**:

1. **Sign In / Providers → Email**: matikan **Confirm email**, lalu simpan.
   Layanan email gratis Supabase hanya bisa mengirim beberapa email per jam. Kalau konfirmasi email tetap aktif, banyak murid yang mendaftar bersamaan tidak akan menerima email dan tidak bisa masuk. Dengan pengaturan ini, murid bisa langsung masuk setelah mendaftar.
2. **URL Configuration**:
   - **Site URL:** alamat website dari Langkah 5 (misalnya `https://halaqah-belajar.vercel.app`). Untuk sementara isi dulu, nanti diperbarui.
   - **Redirect URLs:** tambahkan `https://halaqah-belajar.vercel.app/**`
3. (Opsional) **Emails → Reset Password**: ubah judul dan isi email ke bahasa Indonesia, misalnya *"Atur ulang kata sandi Halaqah Belajar"*. Biarkan `{{ .ConfirmationURL }}` tetap ada di dalam isi email.

## Langkah 4 — Ambil kunci Supabase

Buka **Project Settings → API** (atau **Data API**), lalu salin dua nilai berikut:
- **Project URL** → contoh `https://abcd1234.supabase.co`
- **anon public** key → teks panjang yang diawali `eyJ…` (atau `sb_publishable_…`)

> Jangan pernah membagikan kunci **service_role** / **secret** kepada siapa pun. Website ini tidak memerlukannya.

## Langkah 5 — Tayangkan website di Vercel

1. Buka **vercel.com**, lalu masuk dengan akun GitHub.
2. Klik **Add New → Project**, pilih repositori website ini, lalu klik **Import**.
3. Buka bagian **Environment Variables** dan tambahkan tiga isian:

   | Name | Value |
   |---|---|
   | `NEXT_PUBLIC_SUPABASE_URL` | Project URL dari Langkah 4 |
   | `NEXT_PUBLIC_SUPABASE_ANON_KEY` | anon key dari Langkah 4 |
   | `NEXT_PUBLIC_SITE_URL` | alamat website, misalnya `https://halaqah-belajar.vercel.app` |

4. Klik **Deploy** dan tunggu 2–3 menit. Alamat website akan muncul di layar.
5. Kembali ke Supabase Langkah 3, lalu perbarui **Site URL** dan **Redirect URLs** dengan alamat yang benar.

## Langkah 6 — Jadikan akun Ustadz sebagai admin

1. Buka website, klik **Daftar akun baru**, dan daftar dengan email Ustadz.
2. Di Supabase **SQL Editor**, jalankan perintah ini (ganti emailnya):
   ```sql
   update public.profiles set role = 'admin' where email = 'email-ustadz@contoh.com';
   ```
3. Keluar dari website lalu masuk lagi. Ustadz sekarang masuk ke **Dasbor Ustadz**.

## Langkah 7 — Mulai dipakai

1. **Halaqah → Tambah masjid**, lalu **Tambah halaqah**. Setiap halaqah langsung mendapat **kode 6 huruf**.
2. Di halaman halaqah, isi **jadwal rutin**.
3. Bagikan ke murid: alamat website dan kode halaqahnya.
4. Murid mendaftar, mengisi data diri, lalu memasukkan kode.
5. **Materi → pilih halaqah → Tambah materi**. Setelah itu, di halaman materi, **Buat set soal** dan tambahkan soal pilihan ganda.

---

## Hal penting yang perlu diketahui

- **Proyek "tertidur":** Supabase gratis menghentikan sementara proyek yang tidak dibuka **7 hari berturut-turut**. Jika itu terjadi, masuk ke supabase.com lalu klik **Restore project**. Data tidak hilang. Selama murid membuka website setiap pekan, hal ini tidak akan terjadi.
- **Batas gratis:** database sekitar 500 MB dan penyimpanan file sekitar 1 GB. Ini cukup untuk ratusan murid dan ratusan PDF. Simpan video dan audio di YouTube atau Google Drive, lalu tempel tautannya saja.
- **Murid lupa kata sandi:** murid bisa memakai **Lupa kata sandi?** di halaman masuk. Kalau emailnya tidak sampai karena batas email, Ustadz bisa membuka Supabase **Authentication → Users**, memilih murid tersebut, lalu menekan **Send password recovery** beberapa saat kemudian.
- **Kode halaqah tersebar:** buka halaqah lalu klik **Buat kode baru**. Murid yang sudah bergabung tidak terpengaruh.
- **Murid salah mengerjakan atau HP mati di tengah soal:** buka set soal, lalu di bagian *Hasil murid* klik **Hapus nilai & izinkan ulang**.
- **Domain sendiri (opsional):** beli domain `.id` atau `.com` (sekitar Rp150 ribu per tahun), lalu tambahkan di Vercel → Project → Settings → Domains.

## Untuk pengembang

```bash
cp .env.example .env.local   # isi kunci Supabase
npm install
npm run dev                  # http://localhost:3000
npm test                     # uji unit
PGHOST=localhost PGUSER=postgres npm run test:db   # uji database & keamanan (Postgres 16 lokal)
PW_CHANNEL=chrome npm run test:e2e                 # uji tampilan dasar
bash scripts/gabung-sql.sh   # wajib setelah mengubah migrasi
```

Struktur: `src/app/(auth)` untuk halaman masuk dan daftar, `src/app/(murid)` untuk halaman murid, `src/app/admin` untuk halaman Ustadz, dan `supabase/migrations` untuk skema serta aturan keamanan. Semua hak akses dijaga oleh Row Level Security di database.
