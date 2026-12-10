import { Card, Field, Input, Judul, Select } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { RingkasMurajaah, type Murajaah } from "@/components/BarisMurajaah";
import { ambilSesi } from "@/lib/sesi";
import { LABEL_JENIS, LABEL_PENILAIAN, SURAH, ringkasMurajaah } from "@/lib/quran";
import { bagianWIB } from "@/lib/waktu";
import { catatMurajaah, hapusMurajaah } from "./actions";

export const metadata = { title: "Murajaah — Halaqah Belajar" };

export default async function HalamanMurajaah() {
  const { supabase, profil } = await ambilSesi();
  const { data } = await supabase
    .from("murajaah")
    .select("*")
    .eq("murid_id", profil.id)
    .order("tanggal", { ascending: false })
    .order("created_at", { ascending: false })
    .returns<Murajaah[]>();
  const catatan = data ?? [];
  const r = ringkasMurajaah(catatan);

  return (
    <>
      <Judul sub="Catat setiap setoran hafalan dan murajaah Anda">Murajaah</Judul>
      <div className="mb-4 grid grid-cols-2 gap-3">
        <Card className="text-center">
          <p className="text-3xl font-bold text-hijau-700">{r.setoran}</p>
          <p className="text-sm text-stone-600">Setoran</p>
        </Card>
        <Card className="text-center">
          <p className="text-3xl font-bold text-hijau-700">{r.ayatBaru}</p>
          <p className="text-sm text-stone-600">Ayat hafalan baru</p>
        </Card>
      </div>
      {r.surahSelesai.length > 0 && (
        <Card className="mb-4">
          <p className="text-sm">
            <b>Surah yang sudah lengkap dihafal:</b> {r.surahSelesai.join(", ")}
          </p>
        </Card>
      )}

      <Card className="mb-4">
        <h2 className="mb-3 font-semibold">Catat setoran</h2>
        <FormAksi aksi={catatMurajaah} tombol="Simpan setoran" className="grid grid-cols-2 gap-3">
          <div className="col-span-2">
            <Field label="Surah">
              <Select name="surat" defaultValue="78" required>
                {SURAH.map((s) => (
                  <option key={s.no} value={s.no}>
                    {s.no}. {s.nama} ({s.ayat} ayat)
                  </option>
                ))}
              </Select>
            </Field>
          </div>
          <Field label="Dari ayat">
            <Input name="ayat_dari" type="number" inputMode="numeric" min={1} defaultValue={1} required />
          </Field>
          <Field label="Sampai ayat">
            <Input name="ayat_sampai" type="number" inputMode="numeric" min={1} required />
          </Field>
          <Field label="Jenis">
            <Select name="jenis" defaultValue="murajaah">
              {Object.entries(LABEL_JENIS).map(([k, v]) => (
                <option key={k} value={k}>
                  {v}
                </option>
              ))}
            </Select>
          </Field>
          <Field label="Kelancaran">
            <Select name="penilaian" defaultValue="lancar">
              {Object.entries(LABEL_PENILAIAN).map(([k, v]) => (
                <option key={k} value={k}>
                  {v}
                </option>
              ))}
            </Select>
          </Field>
          <div className="col-span-2">
            <Field label="Tanggal">
              <Input name="tanggal" type="date" defaultValue={bagianWIB(new Date()).isoTanggal} required />
            </Field>
          </div>
        </FormAksi>
      </Card>

      <h2 className="mb-2 font-semibold">Riwayat</h2>
      <div className="space-y-2">
        {catatan.map((m) => (
          <Card key={m.id} className="flex items-start justify-between gap-2">
            <RingkasMurajaah m={m} />
            {!m.disimak && (
              <form action={hapusMurajaah}>
                <input type="hidden" name="id" value={m.id} />
                <button className="text-xs text-red-600 underline">Hapus</button>
              </form>
            )}
          </Card>
        ))}
        {catatan.length === 0 && <p className="text-stone-600">Belum ada catatan.</p>}
      </div>
    </>
  );
}
