export function rataRata(nilai: number[]): number | null {
  if (nilai.length === 0) return null;
  return Math.round((nilai.reduce((a, b) => a + b, 0) / nilai.length) * 10) / 10;
}

export type BarisRekap = { id: string; nama: string; skor: Record<string, number>; rata: number | null; dikerjakan: number };

/** Rekap nilai: satu baris per murid, kolom per set soal. Rata-rata dari soal yang dikerjakan. */
export function buatRekap(
  murid: { id: string; nama_lengkap: string }[],
  set: { id: string }[],
  jawaban: { murid_id: string; soal_set_id: string; skor: number }[],
): BarisRekap[] {
  const idSet = new Set(set.map((s) => s.id));
  return murid
    .map((m) => {
      const skor: Record<string, number> = {};
      for (const j of jawaban) if (j.murid_id === m.id && idSet.has(j.soal_set_id)) skor[j.soal_set_id] = j.skor;
      const daftar = Object.values(skor);
      return { id: m.id, nama: m.nama_lengkap, skor, rata: rataRata(daftar), dikerjakan: daftar.length };
    })
    .sort((a, b) => a.nama.localeCompare(b.nama, "id"));
}
