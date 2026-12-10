import Link from "next/link";
import { Card, Judul } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { rataRata } from "@/lib/rekap";
import { formatWIB } from "@/lib/waktu";

export const metadata = { title: "Nilai — Halaqah Belajar" };

type Baris = { skor: number; benar: number; total: number; dikirim_pada: string; soal_set: { id: string; judul: string; materi: { judul: string; halaqah: { nama: string } } } };

export default async function HalamanNilai() {
  const { supabase, profil } = await ambilSesi();
  const { data } = await supabase
    .from("jawaban")
    .select("skor, benar, total, dikirim_pada, soal_set(id, judul, materi(judul, halaqah(nama)))")
    .eq("murid_id", profil.id)
    .order("dikirim_pada", { ascending: false })
    .returns<Baris[]>();
  const nilai = data ?? [];
  const rata = rataRata(nilai.map((n) => n.skor));

  return (
    <>
      <Judul sub="Hasil latihan soal yang sudah Anda kerjakan">Nilai saya</Judul>
      <div className="mb-4 grid grid-cols-2 gap-3">
        <Card className="text-center">
          <p className="text-3xl font-bold text-hijau-700">{rata ?? "–"}</p>
          <p className="text-sm text-stone-600">Rata-rata</p>
        </Card>
        <Card className="text-center">
          <p className="text-3xl font-bold text-hijau-700">{nilai.length}</p>
          <p className="text-sm text-stone-600">Latihan dikerjakan</p>
        </Card>
      </div>
      <div className="space-y-2">
        {nilai.map((n) => (
          <Link key={n.soal_set.id} href={`/soal/${n.soal_set.id}`} className="block">
            <Card className="flex items-center justify-between gap-3 hover:border-hijau-600">
              <span>
                <span className="font-medium">{n.soal_set.judul}</span>
                <span className="block text-xs text-stone-600">
                  {n.soal_set.materi.judul} · {n.soal_set.materi.halaqah.nama} · {formatWIB(n.dikirim_pada, "tanggal")}
                </span>
              </span>
              <span className="text-right">
                <span className="block text-2xl font-bold text-hijau-700">{n.skor}</span>
                <span className="text-xs text-stone-500">
                  {n.benar}/{n.total}
                </span>
              </span>
            </Card>
          </Link>
        ))}
        {nilai.length === 0 && <p className="text-stone-600">Belum ada latihan yang dikerjakan.</p>}
      </div>
    </>
  );
}
