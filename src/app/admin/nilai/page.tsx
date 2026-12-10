import Link from "next/link";
import { Judul, Tabel, TautanTombol } from "@/components/ui";
import { PilihHalaqah } from "@/components/PilihHalaqah";
import { wajibAdmin } from "@/lib/sesi";
import { ambilRekap } from "./data";

export const metadata = { title: "Rekap nilai — Admin" };

export default async function RekapNilai({ searchParams }: { searchParams: Promise<{ h?: string }> }) {
  const { h } = await searchParams;
  const { supabase } = await wajibAdmin();
  const rekap = h ? await ambilRekap(supabase, h) : null;
  const sekarang = Date.now();

  return (
    <>
      <Judul sub="Nilai setiap murid per set soal">Rekap nilai</Judul>
      <PilihHalaqah supabase={supabase} terpilih={h} semua={false} />
      {rekap && (
        <>
          <div className="mb-3">
            <TautanTombol href={`/admin/nilai/unduh?h=${h}`} varian="kedua" prefetch={false}>
              ⬇ Unduh Excel (CSV)
            </TautanTombol>
          </div>
          <Tabel kepala={["Nama", ...rekap.set.map((s) => s.judul), "Rata-rata"]}>
            {rekap.baris.map((b) => (
              <tr key={b.id}>
                <td className="px-3 py-2 whitespace-nowrap">{b.nama}</td>
                {rekap.set.map((s) => (
                  <td key={s.id} className="px-3 py-2 text-center">
                    {b.skor[s.id] ?? (
                      <span className="text-xs text-stone-400">{new Date(s.ditutup_pada).getTime() > sekarang ? "belum" : "–"}</span>
                    )}
                  </td>
                ))}
                <td className="px-3 py-2 text-center font-semibold">{b.rata ?? "–"}</td>
              </tr>
            ))}
            {rekap.baris.length === 0 && (
              <tr>
                <td colSpan={rekap.set.length + 2} className="px-3 py-4 text-center text-stone-500">
                  Belum ada murid di halaqah ini.
                </td>
              </tr>
            )}
          </Tabel>
          {rekap.set.length > 0 && (
            <p className="mt-2 text-xs text-stone-500">
              &quot;belum&quot; = soal masih terbuka dan murid belum mengerjakan. Klik judul set di{" "}
              <Link href="/admin/materi" className="underline">
                Materi
              </Link>{" "}
              untuk melihat detail.
            </p>
          )}
        </>
      )}
    </>
  );
}
