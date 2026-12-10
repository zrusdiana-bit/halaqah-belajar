// Nama surah (ejaan Kemenag RI) dan jumlah ayatnya.
const DATA = `Al-Fatihah:7|Al-Baqarah:286|Ali 'Imran:200|An-Nisa':176|Al-Ma'idah:120|Al-An'am:165|Al-A'raf:206|Al-Anfal:75|At-Taubah:129|Yunus:109|Hud:123|Yusuf:111|Ar-Ra'd:43|Ibrahim:52|Al-Hijr:99|An-Nahl:128|Al-Isra':111|Al-Kahf:110|Maryam:98|Taha:135|Al-Anbiya':112|Al-Hajj:78|Al-Mu'minun:118|An-Nur:64|Al-Furqan:77|Asy-Syu'ara':227|An-Naml:93|Al-Qasas:88|Al-'Ankabut:69|Ar-Rum:60|Luqman:34|As-Sajdah:30|Al-Ahzab:73|Saba':54|Fatir:45|Yasin:83|As-Saffat:182|Sad:88|Az-Zumar:75|Gafir:85|Fussilat:54|Asy-Syura:53|Az-Zukhruf:89|Ad-Dukhan:59|Al-Jasiyah:37|Al-Ahqaf:35|Muhammad:38|Al-Fath:29|Al-Hujurat:18|Qaf:45|Az-Zariyat:60|At-Tur:49|An-Najm:62|Al-Qamar:55|Ar-Rahman:78|Al-Waqi'ah:96|Al-Hadid:29|Al-Mujadilah:22|Al-Hasyr:24|Al-Mumtahanah:13|As-Saff:14|Al-Jumu'ah:11|Al-Munafiqun:11|At-Tagabun:18|At-Talaq:12|At-Tahrim:12|Al-Mulk:30|Al-Qalam:52|Al-Haqqah:52|Al-Ma'arij:44|Nuh:28|Al-Jinn:28|Al-Muzzammil:20|Al-Muddassir:56|Al-Qiyamah:40|Al-Insan:31|Al-Mursalat:50|An-Naba':40|An-Nazi'at:46|'Abasa:42|At-Takwir:29|Al-Infitar:19|Al-Mutaffifin:36|Al-Insyiqaq:25|Al-Buruj:22|At-Tariq:17|Al-A'la:19|Al-Gasyiyah:26|Al-Fajr:30|Al-Balad:20|Asy-Syams:15|Al-Lail:21|Ad-Duha:11|Asy-Syarh:8|At-Tin:8|Al-'Alaq:19|Al-Qadr:5|Al-Bayyinah:8|Az-Zalzalah:8|Al-'Adiyat:11|Al-Qari'ah:11|At-Takasur:8|Al-'Asr:3|Al-Humazah:9|Al-Fil:5|Quraisy:4|Al-Ma'un:7|Al-Kausar:3|Al-Kafirun:6|An-Nasr:3|Al-Lahab:5|Al-Ikhlas:4|Al-Falaq:5|An-Nas:6`;

export type Surah = { no: number; nama: string; ayat: number };

export const SURAH: Surah[] = DATA.split("|").map((s, i) => {
  const [nama, ayat] = s.split(":");
  return { no: i + 1, nama, ayat: Number(ayat) };
});

export function validasiRentang(surat: number, dari: number, sampai: number): string | null {
  const s = SURAH[surat - 1];
  if (!s) return "Pilih surah";
  if (!Number.isInteger(dari) || !Number.isInteger(sampai) || dari < 1) return "Isi nomor ayat dengan benar";
  if (sampai < dari) return "Ayat akhir tidak boleh lebih kecil dari ayat awal";
  if (sampai > s.ayat) return `${s.nama} hanya ${s.ayat} ayat`;
  return null;
}

export const LABEL_PENILAIAN = { lancar: "Lancar", kurang_lancar: "Kurang lancar", ulang: "Perlu diulang" } as const;
export const LABEL_JENIS = { ziyadah: "Hafalan baru", murajaah: "Murajaah" } as const;

type Catatan = { surat: number; ayat_dari: number; ayat_sampai: number; jenis: string };

/** Jumlah setoran, ayat hafalan baru (tanpa hitung ganda), dan surah yang hafalannya lengkap. */
export function ringkasMurajaah(catatan: Catatan[]) {
  const perSurah = new Map<number, Set<number>>();
  for (const c of catatan) {
    if (c.jenis !== "ziyadah") continue;
    const ayat = perSurah.get(c.surat) ?? new Set<number>();
    for (let a = c.ayat_dari; a <= c.ayat_sampai; a++) ayat.add(a);
    perSurah.set(c.surat, ayat);
  }
  let ayatBaru = 0;
  const surahSelesai: string[] = [];
  for (const [no, ayat] of [...perSurah].sort((a, b) => a[0] - b[0])) {
    ayatBaru += ayat.size;
    if (ayat.size === SURAH[no - 1].ayat) surahSelesai.push(SURAH[no - 1].nama);
  }
  return { setoran: catatan.length, ayatBaru, surahSelesai };
}
