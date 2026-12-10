import Link from "next/link";
import { Card, Field, Input } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { FieldWaktu } from "@/components/FieldWaktu";
import { wajibAdmin } from "@/lib/sesi";
import { formatWIB } from "@/lib/waktu";
import { buatSoalSet } from "../../soal/actions";

type SoalSet = { id: string; judul: string; dibuka_pada: string; ditutup_pada: string; soal: { count: number }[]; jawaban: { count: number }[] };

export async function DaftarSoalSet({ materiId }: { materiId: string }) {
  const { supabase } = await wajibAdmin();
  const { data: set } = await supabase
    .from("soal_set")
    .select("id, judul, dibuka_pada, ditutup_pada, soal(count), jawaban(count)")
    .eq("materi_id", materiId)
    .order("dibuka_pada")
    .returns<SoalSet[]>();
  return (
    <Card>
      <h2 className="mb-2 font-semibold">Soal latihan</h2>
      <ul className="mb-4 divide-y divide-stone-100">
        {set?.map((s) => (
          <li key={s.id}>
            <Link href={`/admin/soal/${s.id}`} className="block py-2">
              <span className="font-medium">{s.judul}</span>
              <span className="block text-xs text-stone-600">
                {s.soal[0]?.count ?? 0} soal · {s.jawaban[0]?.count ?? 0} murid mengerjakan · {formatWIB(s.dibuka_pada, "lengkap")} s.d.{" "}
                {formatWIB(s.ditutup_pada, "lengkap")}
              </span>
            </Link>
          </li>
        ))}
        {!set?.length && <li className="py-2 text-sm text-stone-500">Belum ada soal.</li>}
      </ul>
      <h3 className="mb-2 text-sm font-semibold">Buat set soal baru</h3>
      <FormAksi aksi={buatSoalSet} tombol="Buat set soal">
        <input type="hidden" name="materi_id" value={materiId} />
        <Field label="Judul">
          <Input name="judul" placeholder="Contoh: Refleksi pekan 1" required />
        </Field>
        <FieldWaktu />
      </FormAksi>
    </Card>
  );
}
