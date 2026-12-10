import Link from "next/link";
import { Card, Judul } from "@/components/ui";
import { PilihHalaqah } from "@/components/PilihHalaqah";
import { wajibAdmin } from "@/lib/sesi";
import { formatWIB } from "@/lib/waktu";
import { FormMateri } from "./FormMateri";
import { simpanMateri } from "./actions";

export const metadata = { title: "Materi — Admin" };

export default async function HalamanMateriAdmin({ searchParams }: { searchParams: Promise<{ h?: string }> }) {
  const { h } = await searchParams;
  const { supabase } = await wajibAdmin();
  const { data: materi } = h
    ? await supabase
        .from("materi")
        .select("id, judul, tanggal, pdf_path, tautan_media, soal_set(count)")
        .eq("halaqah_id", h)
        .order("tanggal", { ascending: false })
        .returns<{ id: string; judul: string; tanggal: string; pdf_path: string | null; tautan_media: string | null; soal_set: { count: number }[] }[]>()
    : { data: null };

  return (
    <>
      <Judul sub="Bahan kajian dan soal latihan per halaqah">Materi</Judul>
      <PilihHalaqah supabase={supabase} terpilih={h} semua={false} />
      {h && (
        <div className="grid gap-4 md:grid-cols-2">
          <div className="space-y-2">
            {materi?.map((m) => (
              <Link key={m.id} href={`/admin/materi/${m.id}`}>
                <Card className="mb-2 hover:border-hijau-600">
                  <p className="font-medium">{m.judul}</p>
                  <p className="text-xs text-stone-600">
                    {formatWIB(m.tanggal + "T12:00:00+07:00", "tanggal")}
                    {m.pdf_path && " · 📄 PDF"}
                    {m.tautan_media && " · 🎧 Media"}
                    {` · ${m.soal_set[0]?.count ?? 0} set soal`}
                  </p>
                </Card>
              </Link>
            ))}
            {!materi?.length && <p className="text-stone-500">Belum ada materi di halaqah ini.</p>}
          </div>
          <Card>
            <h2 className="mb-3 font-semibold">Tambah materi</h2>
            <FormMateri aksi={simpanMateri} halaqahId={h} tombol="Simpan materi" />
          </Card>
        </div>
      )}
    </>
  );
}
