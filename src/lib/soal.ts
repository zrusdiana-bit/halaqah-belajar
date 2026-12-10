export type SoalValid = { pertanyaan: string; pilihan: string[]; kunci: number };

/** Validasi soal pilihan ganda dari form admin. kunci = indeks pada daftar pilihan asli (termasuk yang kosong). */
export function validasiSoal(pertanyaan: string, pilihanMentah: string[], kunciMentah: number): SoalValid | string {
  const p = pertanyaan.trim();
  if (!p) return "Pertanyaan wajib diisi";
  const terisi = pilihanMentah.map((x, i) => ({ x: x.trim(), i })).filter((o) => o.x);
  if (terisi.length < 2) return "Isi minimal 2 pilihan jawaban";
  if (terisi.length > 5) return "Maksimal 5 pilihan jawaban";
  const kunci = terisi.findIndex((o) => o.i === kunciMentah);
  if (kunci < 0) return "Pilih kunci jawaban pada pilihan yang terisi";
  return { pertanyaan: p, pilihan: terisi.map((o) => o.x), kunci };
}

export const HURUF_PILIHAN = ["A", "B", "C", "D", "E"];
