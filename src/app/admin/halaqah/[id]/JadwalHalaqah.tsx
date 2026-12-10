import { Card, Field, Input, Select } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { wajibAdmin } from "@/lib/sesi";
import { NAMA_HARI, formatWIB } from "@/lib/waktu";
import { jamPendek, type Jadwal } from "@/lib/jadwal";
import { hapusJadwal, hapusPengumuman, tambahJadwal, tambahPengumuman } from "./actions";

export async function JadwalHalaqah({ halaqahId }: { halaqahId: string }) {
  const { supabase } = await wajibAdmin();
  const [{ data: jadwal }, { data: pengumuman }] = await Promise.all([
    supabase.from("jadwal").select("*").eq("halaqah_id", halaqahId).order("hari").order("jam_mulai").returns<Jadwal[]>(),
    supabase
      .from("pengumuman")
      .select("id, isi, berlaku_sampai")
      .eq("halaqah_id", halaqahId)
      .order("created_at", { ascending: false })
      .limit(10),
  ]);

  return (
    <div className="mt-6 grid gap-4 md:grid-cols-2">
      <Card>
        <h2 className="mb-2 font-semibold">Jadwal rutin</h2>
        <ul className="mb-4 divide-y divide-stone-100 text-sm">
          {jadwal?.map((j) => (
            <li key={j.id} className="flex items-center justify-between py-2">
              <span>
                <b>{NAMA_HARI[j.hari]}</b>, {jamPendek(j.jam_mulai)}–{jamPendek(j.jam_selesai)} WIB
                {j.tema && <span className="text-stone-600"> · {j.tema}</span>}
              </span>
              <form action={hapusJadwal}>
                <input type="hidden" name="id" value={j.id} />
                <input type="hidden" name="halaqah_id" value={halaqahId} />
                <button className="text-xs text-red-600 underline">Hapus</button>
              </form>
            </li>
          ))}
          {!jadwal?.length && <li className="py-2 text-stone-500">Belum ada jadwal.</li>}
        </ul>
        <FormAksi aksi={tambahJadwal} tombol="Tambah jadwal" className="grid grid-cols-2 gap-3">
          <input type="hidden" name="halaqah_id" value={halaqahId} />
          <div className="col-span-2">
            <Field label="Hari">
              <Select name="hari" defaultValue="0">
                {NAMA_HARI.map((h, i) => (
                  <option key={h} value={i}>
                    {h}
                  </option>
                ))}
              </Select>
            </Field>
          </div>
          <Field label="Mulai (WIB)">
            <Input name="jam_mulai" type="time" required />
          </Field>
          <Field label="Selesai (WIB)">
            <Input name="jam_selesai" type="time" required />
          </Field>
          <div className="col-span-2">
            <Field label="Tema / kitab">
              <Input name="tema" placeholder="Contoh: Kitab Bulughul Maram" />
            </Field>
          </div>
        </FormAksi>
      </Card>

      <Card>
        <h2 className="mb-2 font-semibold">Pengumuman</h2>
        <ul className="mb-4 divide-y divide-stone-100 text-sm">
          {pengumuman?.map((p) => (
            <li key={p.id} className="flex items-start justify-between gap-2 py-2">
              <span>
                {p.isi}
                <span className="block text-xs text-stone-500">sampai {formatWIB(p.berlaku_sampai + "T00:00:00+07:00", "tanggal")}</span>
              </span>
              <form action={hapusPengumuman}>
                <input type="hidden" name="id" value={p.id} />
                <input type="hidden" name="halaqah_id" value={halaqahId} />
                <button className="text-xs text-red-600 underline">Hapus</button>
              </form>
            </li>
          ))}
          {!pengumuman?.length && <li className="py-2 text-stone-500">Belum ada pengumuman.</li>}
        </ul>
        <FormAksi aksi={tambahPengumuman} tombol="Umumkan">
          <input type="hidden" name="halaqah_id" value={halaqahId} />
          <Field label="Isi pengumuman">
            <Input name="isi" placeholder="Contoh: Kajian pekan ini libur" required />
          </Field>
          <Field label="Tampil sampai tanggal">
            <Input name="berlaku_sampai" type="date" required />
          </Field>
        </FormAksi>
      </Card>
    </div>
  );
}
