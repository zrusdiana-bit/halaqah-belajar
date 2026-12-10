import Link from "next/link";
import { notFound } from "next/navigation";
import { Alert, Button, Card, Field, Input, Judul, Tabel } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { FieldWaktu } from "@/components/FieldWaktu";
import { wajibAdmin } from "@/lib/sesi";
import { HURUF_PILIHAN } from "@/lib/soal";
import { formatWIB } from "@/lib/waktu";
import { hapusSoal, hapusSoalSet, izinkanUlang, pindahSoal, tambahSoal, ubahSoalSet } from "../actions";

type Detail = {
  id: string;
  judul: string;
  dibuka_pada: string;
  ditutup_pada: string;
  materi: { id: string; judul: string };
  soal: { id: string; urutan: number; pertanyaan: string; pilihan: string[]; kunci: number }[];
  jawaban: { skor: number; dikirim_pada: string; profiles: { id: string; nama_lengkap: string } }[];
};

export default async function SoalSetAdmin({ params }: { params: Promise<{ setId: string }> }) {
  const { setId } = await params;
  const { supabase } = await wajibAdmin();
  const { data: s } = await supabase
    .from("soal_set")
    .select("id, judul, dibuka_pada, ditutup_pada, materi(id, judul), soal(id, urutan, pertanyaan, pilihan, kunci), jawaban(skor, dikirim_pada, profiles(id, nama_lengkap))")
    .eq("id", setId)
    .single<Detail>();
  if (!s) notFound();
  const soal = [...s.soal].sort((a, b) => a.urutan - b.urutan);
  const terkunci = s.jawaban.length > 0;

  return (
    <>
      <Link href={`/admin/materi/${s.materi.id}`} className="text-sm text-hijau-700 underline">
        ← {s.materi.judul}
      </Link>
      <Judul sub={`${soal.length} soal · ${s.jawaban.length} murid mengerjakan`}>{s.judul}</Judul>

      <div className="grid gap-4 md:grid-cols-2">
        <div className="space-y-3">
          {terkunci && <Alert>Sudah ada murid yang mengerjakan, jadi soal tidak bisa diubah lagi. Waktu tutup masih bisa diperpanjang.</Alert>}
          {soal.map((q, i) => (
            <Card key={q.id}>
              <p className="mb-2 font-medium">
                {i + 1}. {q.pertanyaan}
              </p>
              <ol className="space-y-1 text-sm">
                {q.pilihan.map((p, k) => (
                  <li key={k} className={k === q.kunci ? "font-semibold text-hijau-700" : ""}>
                    {HURUF_PILIHAN[k]}. {p} {k === q.kunci && "✓"}
                  </li>
                ))}
              </ol>
              {!terkunci && (
                <div className="mt-2 flex gap-3 text-xs">
                  {(["naik", "turun"] as const).map((arah) => (
                    <form key={arah} action={pindahSoal}>
                      <input type="hidden" name="id" value={q.id} />
                      <input type="hidden" name="soal_set_id" value={s.id} />
                      <input type="hidden" name="arah" value={arah} />
                      <button className="text-hijau-700 underline">{arah === "naik" ? "↑ Naik" : "↓ Turun"}</button>
                    </form>
                  ))}
                  <form action={hapusSoal}>
                    <input type="hidden" name="id" value={q.id} />
                    <input type="hidden" name="soal_set_id" value={s.id} />
                    <button className="text-red-600 underline">Hapus</button>
                  </form>
                </div>
              )}
            </Card>
          ))}
          {soal.length === 0 && <p className="text-stone-500">Belum ada soal. Tambahkan di samping.</p>}
        </div>

        <div className="space-y-4">
          {!terkunci && (
            <Card>
              <h2 className="mb-3 font-semibold">Tambah soal</h2>
              <FormAksi aksi={tambahSoal} tombol="Tambah soal">
                <input type="hidden" name="soal_set_id" value={s.id} />
                <Field label="Pertanyaan">
                  <Input name="pertanyaan" required />
                </Field>
                <fieldset className="space-y-2">
                  <legend className="mb-1 text-sm font-medium text-stone-700">Pilihan jawaban (centang kunci)</legend>
                  {HURUF_PILIHAN.map((h, i) => (
                    <div key={h} className="flex items-center gap-2">
                      <input type="radio" name="kunci" value={i} aria-label={`Kunci ${h}`} defaultChecked={i === 0} className="size-5" />
                      <span className="w-4 text-sm">{h}.</span>
                      <Input name={`pilihan_${i}`} required={i < 2} placeholder={i < 2 ? "Wajib" : "Opsional"} />
                    </div>
                  ))}
                </fieldset>
              </FormAksi>
            </Card>
          )}
          <Card>
            <h2 className="mb-3 font-semibold">Pengaturan</h2>
            <FormAksi aksi={ubahSoalSet} tombol="Simpan pengaturan">
              <input type="hidden" name="id" value={s.id} />
              <Field label="Judul">
                <Input name="judul" defaultValue={s.judul} required />
              </Field>
              <FieldWaktu dibuka={s.dibuka_pada} ditutup={s.ditutup_pada} />
            </FormAksi>
          </Card>
        </div>
      </div>

      <h2 className="mt-6 mb-2 font-semibold">Hasil murid</h2>
      <Tabel kepala={["Nama", "Nilai", "Dikirim", ""]}>
        {[...s.jawaban]
          .sort((a, b) => a.profiles.nama_lengkap.localeCompare(b.profiles.nama_lengkap))
          .map((j) => (
            <tr key={j.profiles.id}>
              <td className="px-3 py-2">{j.profiles.nama_lengkap}</td>
              <td className="px-3 py-2 font-semibold">{j.skor}</td>
              <td className="px-3 py-2 text-xs">{formatWIB(j.dikirim_pada, "lengkap")}</td>
              <td className="px-3 py-2 text-right">
                <form action={izinkanUlang}>
                  <input type="hidden" name="soal_set_id" value={s.id} />
                  <input type="hidden" name="murid_id" value={j.profiles.id} />
                  <button className="text-xs text-red-600 underline">Hapus nilai & izinkan ulang</button>
                </form>
              </td>
            </tr>
          ))}
        {s.jawaban.length === 0 && (
          <tr>
            <td colSpan={4} className="px-3 py-4 text-center text-stone-500">
              Belum ada yang mengerjakan.
            </td>
          </tr>
        )}
      </Tabel>

      <details className="mt-8">
        <summary className="cursor-pointer text-sm text-red-700">Hapus set soal</summary>
        <form action={hapusSoalSet} className="mt-2">
          <input type="hidden" name="id" value={s.id} />
          <input type="hidden" name="materi_id" value={s.materi.id} />
          <p className="mb-2 text-sm">Semua soal dan nilai murid di set ini ikut terhapus.</p>
          <Button varian="bahaya">Ya, hapus set soal ini</Button>
        </form>
      </details>
    </>
  );
}
