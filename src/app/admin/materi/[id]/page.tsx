import Link from "next/link";
import { notFound } from "next/navigation";
import { Button, Card, Judul } from "@/components/ui";
import { wajibAdmin } from "@/lib/sesi";
import { FormMateri } from "../FormMateri";
import { hapusMateri, hapusPDF, simpanMateri } from "../actions";
import { DaftarSoalSet } from "./DaftarSoalSet";

export default async function DetailMateriAdmin({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { supabase } = await wajibAdmin();
  const { data: m } = await supabase
    .from("materi")
    .select("id, halaqah_id, judul, tanggal, ringkasan, pdf_path, tautan_media, halaqah(nama)")
    .eq("id", id)
    .single<{ id: string; halaqah_id: string; judul: string; tanggal: string; ringkasan: string | null; pdf_path: string | null; tautan_media: string | null; halaqah: { nama: string } }>();
  if (!m) notFound();

  return (
    <>
      <Link href={`/admin/materi?h=${m.halaqah_id}`} className="text-sm text-hijau-700 underline">
        ← Materi {m.halaqah.nama}
      </Link>
      <Judul>{m.judul}</Judul>
      <div className="grid gap-4 md:grid-cols-2">
        <Card>
          <FormMateri aksi={simpanMateri} halaqahId={m.halaqah_id} materi={m} tombol="Simpan perubahan" />
          {m.pdf_path && (
            <form action={hapusPDF} className="mt-3 text-sm">
              <input type="hidden" name="id" value={m.id} />
              📄 PDF terlampir. <button className="text-red-600 underline">Hapus PDF</button>
            </form>
          )}
        </Card>
        <DaftarSoalSet materiId={m.id} />
      </div>
      <details className="mt-8">
        <summary className="cursor-pointer text-sm text-red-700">Hapus materi</summary>
        <form action={hapusMateri} className="mt-2">
          <input type="hidden" name="id" value={m.id} />
          <p className="mb-2 text-sm">Soal dan nilai murid untuk materi ini ikut terhapus.</p>
          <Button varian="bahaya">Ya, hapus materi ini</Button>
        </form>
      </details>
    </>
  );
}
