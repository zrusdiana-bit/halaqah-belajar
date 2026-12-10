# Rancangan Website Belajar Murid

*Disusun 10 Desember 2026 untuk Ustadz Asep Zaenudin Rusdiana. Status: disetujui Ustadz pada 10 Desember 2026.*

## 1. Tujuan

Ustadz mengajar di banyak masjid dan ingin satu tempat bagi seluruh murid untuk belajar bersama. Setiap murid punya akun sendiri, mengisi datanya sendiri, mengerjakan soal refleksi dari materi yang sudah diberikan, lalu melihat nilai yang ia peroleh. Ustadz memakai website yang sama untuk mengatur jadwal, membuat soal, membagikan bahan kajian, dan memantau semua murid. Website harus gratis, baik bagi murid maupun bagi Ustadz.

**Ukuran berhasil:** murid membuka website dari HP setelah kajian, mengerjakan soal refleksi, dan langsung tahu nilainya. Ustadz bisa melihat rekap per masjid tanpa mencatat manual.

**Yang tidak boleh terjadi:** murid bisa melihat data atau nilai murid lain, orang asing bisa ikut mendaftar sembarangan, atau website tiba-tiba memerlukan biaya.

## 2. Pengguna dan perannya

| Peran | Yang bisa dilakukan |
|---|---|
| **Murid** | Daftar dan masuk, mengisi data diri, mencatat murajaah, melihat jadwal halaqahnya, membaca bahan kajian, mengerjakan soal, melihat nilainya sendiri |
| **Ustadz (admin)** | Semua di atas untuk seluruh murid, ditambah mengelola masjid dan halaqah, jadwal, bahan kajian, soal, memverifikasi murajaah, melihat dan mengunduh rekap nilai |

## 3. Fitur

**a. Pendaftaran dan login.** Murid mendaftar dengan email dan kata sandi, lalu memasukkan **kode halaqah** yang Ustadz bagikan di kelas. Tanpa kode yang benar, akun tidak masuk ke halaqah mana pun dan tidak bisa melihat materi. Ada fitur lupa kata sandi lewat email.

**b. Data murid.** Nama lengkap, nama panggilan, jenis kelamin, tanggal lahir, nomor WhatsApp, nama wali dan nomor wali (untuk murid anak), alamat singkat, masjid dan halaqah. Murid mengisi dan memperbarui sendiri. Ustadz bisa melihat semuanya, menyaring per masjid, dan mengunduh sebagai file Excel/CSV.

**c. Murajaah.** Murid mencatat setiap setoran: tanggal, surat, ayat dari sampai, jenis (hafalan baru atau murajaah), dan penilaian diri (lancar, kurang lancar, perlu diulang). Ustadz bisa menandai catatan sebagai "sudah disimak" dan memberi catatan singkat. Murid melihat riwayat dan ringkasan, misalnya jumlah juz atau surat yang sudah dihafal.

**d. Jadwal mengaji.** Ustadz membuat jadwal rutin per halaqah (hari, jam, masjid, tema) dan bisa menambahkan pengumuman, misalnya "libur pekan ini". Murid melihat jadwal halaqahnya di halaman depan setelah login.

**e. Bahan kajian.** Ustadz menambahkan materi per halaqah: judul, tanggal, ringkasan, lampiran PDF, dan tautan audio atau video (YouTube atau Google Drive). Murid membaca dan mengunduh.

**f. Soal refleksi.** Setiap materi bisa punya satu set soal. Semua soal berbentuk **pilihan ganda** dan dinilai otomatis, sehingga nilai langsung keluar begitu murid selesai mengerjakan (keputusan Ustadz).

Ustadz mengatur kapan soal dibuka dan ditutup. Murid mengerjakan satu kali per set soal.

**g. Nilai.** Murid melihat daftar latihan yang sudah dikerjakan beserta nilainya dan rata-ratanya. Nilai tampil langsung setelah murid mengirim jawaban, bersama kunci jawaban setelah soal ditutup. Ustadz melihat rekap per halaqah dan per murid, dan bisa mengunduhnya.

## 4. Cara pembuatan yang dipilih

Ada dua cara yang dipertimbangkan:

1. **Website sendiri + database gratis** (dipilih Ustadz). Semua fitur menyatu, setiap murid punya akun dan hanya melihat datanya sendiri.
2. **Rangkaian Google (Sites, Forms, Sheets, Drive).** Lebih cepat jadi, tetapi tidak ada akun murid yang sesungguhnya, data tersebar di banyak file, dan sulit membatasi siapa melihat apa. Karena itu tidak dipilih.

**Teknologi (pilihan saya):**
- **Tampilan website:** Next.js dalam bahasa Indonesia, dirancang untuk HP lebih dulu.
- **Login, database, dan penyimpanan file:** Supabase paket gratis. Aturan keamanan dipasang di tingkat database, sehingga murid hanya bisa membaca dan mengubah datanya sendiri.
- **Hosting:** Vercel paket gratis. Alamat awalnya berbentuk `nama-website.vercel.app`. Domain sendiri (.id/.com) bisa ditambahkan kapan saja dengan biaya sekitar Rp150 ribu per tahun, dan itu tidak wajib.
- **Kode disimpan** di repositori GitHub milik Ustadz.

**Batas paket gratis Supabase** (perlu dicek ulang di halaman harga resmi saat mendaftar): sekitar 500 MB database, 1 GB penyimpanan file, dan 50 ribu pengguna aktif per bulan. Untuk ratusan murid, ini lebih dari cukup. Supaya penyimpanan file tidak cepat penuh, audio dan video cukup ditautkan dari YouTube atau Google Drive, sedangkan yang diunggah langsung hanya PDF. Proyek gratis akan "tertidur" kalau sepekan penuh tidak ada yang membuka website. Ustadz bisa membangunkannya lagi dengan satu klik, dan hal ini jarang terjadi selama murid aktif setiap pekan.

## 5. Yang perlu Ustadz siapkan nanti

Ustadz cukup membuat tiga akun gratis: GitHub, Supabase, dan Vercel. Saya akan memandu langkahnya satu per satu saat tiba waktunya. Setelah itu, saya yang membangun dan memasang websitenya.

## 6. Urutan pengerjaan

1. Login, pendaftaran dengan kode halaqah, data murid, pengelolaan masjid dan halaqah.
2. Jadwal dan bahan kajian.
3. Soal refleksi dan nilai (inti website).
4. Murajaah.
5. Rekap dan unduhan untuk Ustadz.

Setiap tahap bisa langsung dicoba Ustadz sebelum lanjut ke tahap berikutnya.

## 7. Belum termasuk (bisa ditambahkan nanti)

- Peran asisten pengajar atau wali murid yang punya akun sendiri.
- Pengingat lewat WhatsApp.
- Aplikasi HP terpisah (website sudah bisa dipasang ke layar utama HP).
- Pembayaran atau infak online.

## 8. Keputusan yang sudah diambil

- Murid bergabung ke halaqah dengan **kode halaqah**, bukan disetujui satu per satu.
- Login memakai **email dan kata sandi**.
- Soal hanya **pilihan ganda**, dinilai otomatis (keputusan Ustadz).
- Kunci jawaban baru ditampilkan ke murid **setelah soal ditutup**, agar tidak tersebar ke murid lain.
- Setiap set soal dikerjakan **satu kali**.
- Murajaah diisi murid dan **bisa diverifikasi** Ustadz.
- Satu murid bisa ikut **lebih dari satu halaqah**.
