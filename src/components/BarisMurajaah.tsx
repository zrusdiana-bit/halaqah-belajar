import { SURAH, LABEL_JENIS, LABEL_PENILAIAN } from "@/lib/quran";
import { formatWIB } from "@/lib/waktu";

export type Murajaah = {
  id: string;
  tanggal: string;
  surat: number;
  ayat_dari: number;
  ayat_sampai: number;
  jenis: keyof typeof LABEL_JENIS;
  penilaian: keyof typeof LABEL_PENILAIAN;
  disimak: boolean;
  catatan_ustadz: string | null;
};

const WARNA = { lancar: "bg-hijau-100 text-hijau-800", kurang_lancar: "bg-amber-100 text-amber-800", ulang: "bg-red-100 text-red-800" };

export function RingkasMurajaah({ m }: { m: Murajaah }) {
  return (
    <div>
      <p className="font-medium">
        {SURAH[m.surat - 1]?.nama} {m.ayat_dari}–{m.ayat_sampai}
      </p>
      <p className="mt-0.5 flex flex-wrap items-center gap-1 text-xs text-stone-600">
        {formatWIB(m.tanggal + "T12:00:00+07:00", "tanggal")} · {LABEL_JENIS[m.jenis]}
        <span className={`rounded px-1.5 py-0.5 ${WARNA[m.penilaian]}`}>{LABEL_PENILAIAN[m.penilaian]}</span>
        {m.disimak && <span className="rounded bg-sky-100 px-1.5 py-0.5 text-sky-800">✓ Disimak Ustadz</span>}
      </p>
      {m.catatan_ustadz && <p className="mt-1 rounded bg-stone-100 p-2 text-sm">💬 {m.catatan_ustadz}</p>}
    </div>
  );
}
