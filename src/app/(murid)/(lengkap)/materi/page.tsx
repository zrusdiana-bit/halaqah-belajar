import Link from "next/link";
import { Card, Judul } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { formatWIB } from "@/lib/waktu";

export const metadata = { title: "Materi — Halaqah Belajar" };

type Materi = { id: string; judul: string; tanggal: string; pdf_path: string | null; tautan_media: string | null; halaqah: { nama: string } };

export default async function HalamanMateri() {
  const { supabase } = await ambilSesi();
  const { data: materi } = await supabase
    .from("materi")
    .select("id, judul, tanggal, pdf_path, tautan_media, halaqah(nama)")
    .order("tanggal", { ascending: false })
    .returns<Materi[]>();
  return (
    <>
      <Judul sub="Bahan kajian dari halaqah yang Anda ikuti">Materi kajian</Judul>
      <div className="space-y-2">
        {materi?.map((m) => (
          <Link key={m.id} href={`/materi/${m.id}`} className="block">
            <Card className="hover:border-hijau-600">
              <p className="font-medium">{m.judul}</p>
              <p className="text-xs text-stone-600">
                {m.halaqah.nama} · {formatWIB(m.tanggal + "T12:00:00+07:00", "tanggal")}
                {m.pdf_path && " · 📄"}
                {m.tautan_media && " · 🎧"}
              </p>
            </Card>
          </Link>
        ))}
        {!materi?.length && <p className="text-stone-600">Belum ada materi.</p>}
      </div>
    </>
  );
}
