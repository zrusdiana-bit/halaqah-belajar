# Panduan memasang Kelas Online

Kelas online menumpang pada website halaqah yang sudah berjalan. Database (Supabase) dan alamat webnya (Vercel) sama. Setelah terpasang, kelas online bisa dibuka di **alamat-website-Anda/kelas**, misalnya `https://halaqah-belajar.vercel.app/kelas`.

Pemasangan cukup sekali dan butuh sekitar 10 menit.

## Langkah 1: Jalankan SQL kelas online

1. Buka **supabase.com**, lalu masuk ke proyek website halaqah.
2. Di menu kiri, klik **SQL Editor**, lalu klik **New query**.
3. Buka file `supabase/migrations/20261213000010_kelas_online.sql`. File yang sama juga ada di Project Files dengan nama `pasang-kelas-online.sql`. Salin seluruh isinya, tempel di SQL Editor, lalu klik **Run**.
4. Pastikan muncul tulisan **Success. No rows returned**.

Jalankan file ini **satu kali saja**. Jangan jalankan ulang `pasang-sekaligus.sql`, karena tabel halaqah sudah ada.

## Langkah 2: Izinkan alamat /kelas untuk tautan email

Tautan konfirmasi pendaftaran dan tautan lupa password harus kembali ke halaman kelas.

1. Di Supabase, buka **Authentication → URL Configuration**.
2. Di bagian **Redirect URLs**, pastikan sudah ada `https://alamat-website-anda/**`. Tanda `**` sudah mencakup `/kelas`. Jika belum ada, klik **Add URL** dan tambahkan.

## Langkah 3: Tayangkan

Begitu perubahan ini digabung (merge) ke cabang `main` di GitHub, Vercel otomatis menayangkan versi baru dalam 2 sampai 3 menit. Pengaturan Supabase di Vercel tidak perlu diubah, karena halaman kelas mengambilnya sendiri dari website.

## Langkah 4: Coba

1. Buka `alamat-website-anda/kelas`. Halaman info kelas akan tampil.
2. Klik **Masuk** dan gunakan akun admin website halaqah Anda. Panel **admin kelas online** akan terbuka.
3. Di tab **Kelas & landing**, ubah nama pengajar, tanggal angkatan, kuota, dan nomor WhatsApp admin, lalu klik **Simpan pengaturan**.
4. Coba daftar dengan email lain untuk melihat alur peserta.

## Cara kerja singkat

- **Akun:** peserta mendaftar dengan email dan password, lalu mengonfirmasi lewat email. Murid halaqah yang sudah punya akun bisa langsung masuk dengan akun yang sama dan melengkapi data kelas.
- **Admin:** siapa pun yang berperan admin di website halaqah otomatis menjadi admin kelas online.
- **Penilaian:** kunci jawaban disimpan di database dan nilai dihitung di server, jadi peserta tidak bisa melihat kunci sebelum menjawab.
- **Nilai akhir:** 70% rata-rata tes harian ditambah 30% ujian akhir. Jika nilai akhir mencapai batas lulus, sertifikat dengan kode unik terbit otomatis.
- **Cek sertifikat:** siapa saja bisa membuka `alamat-website-anda/kelas?kode=KODE` tanpa login. Alamat ini juga tersimpan di QR pada sertifikat.
- **Angkatan baru:** ganti **Nama angkatan** di panel admin. Kuota kursi dihitung ulang untuk angkatan baru, sedangkan peserta lama tetap di angkatannya.
- **Data terpisah:** semua tabel kelas online berawalan `ko_`, dan pendaftar kelas online tidak muncul sebagai murid halaqah.

## Mengubah materi atau soal

Materi dan soal ada di `public/kelas/index.html` (bagian `const BAB`), sedangkan kunci jawabannya ada di tabel `ko_kunci`. Urutan soal dan pilihan di kedua tempat harus sama. Untuk menambah atau mengganti materi, minta bantuan Claude agar keduanya diubah bersamaan.
