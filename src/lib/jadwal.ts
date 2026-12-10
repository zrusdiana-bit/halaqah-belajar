import { bagianWIB } from "@/lib/waktu";

export type Jadwal = {
  id: string;
  halaqah_id: string;
  hari: number;
  jam_mulai: string;
  jam_selesai: string;
  tema: string | null;
};

const keMenit = (jam: string) => {
  const [j, m] = jam.split(":").map(Number);
  return j * 60 + m;
};

/** Pertemuan terdekat yang belum selesai, dihitung dalam WIB. */
export function jadwalBerikutnya<T extends Jadwal>(jadwal: T[], sekarang: Date): T | null {
  if (jadwal.length === 0) return null;
  const { hari, menit } = bagianWIB(sekarang);
  const kini = hari * 1440 + menit;
  const MINGGU = 7 * 1440;
  const jarak = (j: Jadwal) => (j.hari * 1440 + keMenit(j.jam_selesai) - kini + MINGGU) % MINGGU;
  return [...jadwal].sort((a, b) => jarak(a) - jarak(b))[0];
}

export const jamPendek = (jam: string) => jam.slice(0, 5).replace(":", ".");
