import Link from "next/link";
import { notFound } from "next/navigation";
import { Card, Judul, TautanTombol } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { embedYouTube } from "@/lib/media";
import { formatWIB } from "@/lib/waktu";

type Materi = {
  id: string;
  judul: string;
  tanggal: string;
  ringkasan: string | null;
  pdf_path: string | null;
  tautan_media: string | null;
  halaqah: { nama: string };
  soal_set: { id: string; judul: string; dibuka_pada: string; ditutup_pada: string }[];
};

export default async function DetailMateri({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { supabase, profil } = await ambilSesi();
  const { data: m } = await supabase
    .from("materi")
    .select("id, judul, tanggal, ringkasan, pdf_path, tautan_media, halaqah(nama), soal_set(id, judul, dibuka_pada, ditutup_pada)")
    .eq("id", id)
    .single<Materi>();
  if (!m) notFound();

  const [pdf, { data: jawaban }] = await Promise.all([
    m.pdf_path ? supabase.storage.from("materi").createSignedUrl(m.pdf_path, 3600) : Promise.resolve(null),
    supabase.from("jawaban").select("soal_set_id, skor").eq("murid_id", profil.id),
  ]);
  const skor = new Map(jawaban?.map((j) => [j.soal_set_id, j.skor]));
  const video = m.tautan_media ? embedYouTube(m.tautan_media) : null;
  const sekarang = Date.now();

  return (
    <>
      <Link href="/materi" className="text-sm text-hijau-700 underline">
        ← Semua materi
      </Link>
      <Judul sub={`${m.halaqah.nama} · ${formatWIB(m.tanggal + "T12:00:00+07:00", "tanggal")}`}>{m.judul}</Judul>
      <div className="space-y-4">
        {video && (
          <div className="aspect-video overflow-hidden rounded-xl bg-black">
            <iframe src={video} title={m.judul} className="h-full w-full" allowFullScreen />
          </div>
        )}
        {m.tautan_media && !video && (
          <TautanTombol href={m.tautan_media} target="_blank" varian="kedua">
            🎧 Buka audio/video
          </TautanTombol>
        )}
        {m.ringkasan && (
          <Card>
            <p className="whitespace-pre-line">{m.ringkasan}</p>
          </Card>
        )}
        {pdf?.data?.signedUrl && (
          <TautanTombol href={pdf.data.signedUrl} target="_blank" varian="kedua">
            📄 Buka PDF materi
          </TautanTombol>
        )}

        {m.soal_set.length > 0 && (
          <Card>
            <h2 className="mb-2 font-semibold">Soal latihan</h2>
            <ul className="divide-y divide-stone-100">
              {m.soal_set.map((s) => {
                const dibuka = new Date(s.dibuka_pada).getTime() <= sekarang;
                const ditutup = new Date(s.ditutup_pada).getTime() <= sekarang;
                const nilai = skor.get(s.id);
                return (
                  <li key={s.id} className="flex items-center justify-between gap-2 py-2">
                    <span>
                      {s.judul}
                      <span className="block text-xs text-stone-600">
                        {!dibuka
                          ? `Dibuka ${formatWIB(s.dibuka_pada, "lengkap")}`
                          : ditutup
                            ? "Sudah ditutup"
                            : `Ditutup ${formatWIB(s.ditutup_pada, "lengkap")}`}
                      </span>
                    </span>
                    {nilai != null ? (
                      <Link href={`/soal/${s.id}`} className="font-bold text-hijau-700">
                        {nilai}
                      </Link>
                    ) : dibuka && !ditutup ? (
                      <TautanTombol href={`/soal/${s.id}`}>Kerjakan</TautanTombol>
                    ) : (
                      <span className="text-sm text-stone-500">{ditutup ? "Tidak dikerjakan" : "Belum dibuka"}</span>
                    )}
                  </li>
                );
              })}
            </ul>
          </Card>
        )}
      </div>
    </>
  );
}
