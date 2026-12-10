import Link from "next/link";
import { notFound } from "next/navigation";
import { Alert, Card, Judul } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { HURUF_PILIHAN } from "@/lib/soal";
import { formatWIB } from "@/lib/waktu";
import { Kuis } from "./Kuis";

type SoalSet = { id: string; judul: string; dibuka_pada: string; ditutup_pada: string; materi: { id: string; judul: string } };
type Soal = { id: string; urutan: number; pertanyaan: string; pilihan: string[] };

export default async function HalamanSoal({ params }: { params: Promise<{ setId: string }> }) {
  const { setId } = await params;
  const { supabase, profil } = await ambilSesi();
  const { data: set } = await supabase
    .from("soal_set")
    .select("id, judul, dibuka_pada, ditutup_pada, materi(id, judul)")
    .eq("id", setId)
    .single<SoalSet>();
  if (!set) notFound();

  const [{ data: soal }, { data: jawaban }, { data: kunci }] = await Promise.all([
    supabase.from("soal_murid").select("id, urutan, pertanyaan, pilihan").eq("soal_set_id", setId).order("urutan").returns<Soal[]>(),
    supabase.from("jawaban").select("jawaban, benar, total, skor").eq("soal_set_id", setId).eq("murid_id", profil.id).maybeSingle(),
    supabase.from("kunci_murid").select("soal_id, kunci").eq("soal_set_id", setId),
  ]);
  const sekarang = Date.now();
  const belumDibuka = new Date(set.dibuka_pada).getTime() > sekarang;
  const ditutup = new Date(set.ditutup_pada).getTime() <= sekarang;
  const petaKunci = new Map(kunci?.map((k) => [k.soal_id, k.kunci]));

  return (
    <>
      <Link href={`/materi/${set.materi.id}`} className="text-sm text-hijau-700 underline">
        ← {set.materi.judul}
      </Link>
      <Judul sub={ditutup ? "Sudah ditutup" : `Ditutup ${formatWIB(set.ditutup_pada, "lengkap")} WIB`}>{set.judul}</Judul>

      {belumDibuka ? (
        <Alert>Soal ini dibuka {formatWIB(set.dibuka_pada, "lengkap")} WIB.</Alert>
      ) : jawaban ? (
        <div className="space-y-3">
          <Card className="text-center">
            <p className="text-sm text-stone-600">Nilai Anda</p>
            <p className="my-1 text-5xl font-bold text-hijau-700">{jawaban.skor}</p>
            <p>
              {jawaban.benar} dari {jawaban.total} jawaban benar
            </p>
          </Card>
          {!ditutup && <Alert>Pembahasan dan kunci jawaban tampil setelah soal ditutup.</Alert>}
          {ditutup &&
            soal?.map((q, i) => {
              const pilihan = (jawaban.jawaban as Record<string, number>)[q.id];
              const benar = petaKunci.get(q.id);
              return (
                <Card key={q.id}>
                  <p className="mb-2 font-medium">
                    {i + 1}. {q.pertanyaan}
                  </p>
                  <ul className="space-y-1 text-sm">
                    {q.pilihan.map((p, k) => (
                      <li
                        key={k}
                        className={
                          k === benar ? "font-semibold text-hijau-700" : k === pilihan ? "text-red-600 line-through" : "text-stone-700"
                        }
                      >
                        {HURUF_PILIHAN[k]}. {p} {k === benar && "✓"} {k === pilihan && k !== benar && "(jawaban Anda)"}
                      </li>
                    ))}
                  </ul>
                  {pilihan == null && <p className="mt-1 text-xs text-red-600">Tidak dijawab</p>}
                </Card>
              );
            })}
        </div>
      ) : ditutup ? (
        <Alert>Waktu mengerjakan soal ini sudah habis.</Alert>
      ) : soal && soal.length > 0 ? (
        <Kuis setId={set.id} soal={soal} />
      ) : (
        <Alert>Soal belum tersedia.</Alert>
      )}
    </>
  );
}
