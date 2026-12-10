import Link from "next/link";
import { Card, Field, Input, Judul, Select } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { wajibAdmin } from "@/lib/sesi";
import { tambahHalaqah, tambahMasjid } from "../actions";

export const metadata = { title: "Masjid & halaqah — Admin" };

type Masjid = { id: string; nama: string; alamat: string | null; halaqah: { id: string; nama: string; kode: string; anggota_halaqah: { count: number }[] }[] };

export default async function HalamanMasjid() {
  const { supabase } = await wajibAdmin();
  const { data: daftar } = await supabase
    .from("masjid")
    .select("id, nama, alamat, halaqah(id, nama, kode, anggota_halaqah(count))")
    .order("nama")
    .returns<Masjid[]>();

  return (
    <>
      <Judul sub="Setiap halaqah punya kode untuk dibagikan ke murid.">Masjid & halaqah</Judul>
      <div className="space-y-4">
        {daftar?.map((m) => (
          <Card key={m.id}>
            <h2 className="font-semibold">{m.nama}</h2>
            {m.alamat && <p className="text-sm text-stone-600">{m.alamat}</p>}
            <ul className="mt-2 divide-y divide-stone-100">
              {m.halaqah.map((h) => (
                <li key={h.id}>
                  <Link href={`/admin/halaqah/${h.id}`} className="flex items-center justify-between py-2">
                    <span>
                      {h.nama} <span className="text-sm text-stone-500">· {h.anggota_halaqah[0]?.count ?? 0} murid</span>
                    </span>
                    <span className="font-mono text-sm tracking-wider text-hijau-700">{h.kode}</span>
                  </Link>
                </li>
              ))}
              {m.halaqah.length === 0 && <li className="py-2 text-sm text-stone-500">Belum ada halaqah.</li>}
            </ul>
          </Card>
        ))}
      </div>

      <div className="mt-6 grid gap-4 md:grid-cols-2">
        {daftar && daftar.length > 0 && (
          <Card>
            <h2 className="mb-3 font-semibold">Tambah halaqah</h2>
            <FormAksi aksi={tambahHalaqah} tombol="Tambah halaqah">
              <Field label="Masjid">
                <Select name="masjid_id" required>
                  {daftar.map((m) => (
                    <option key={m.id} value={m.id}>
                      {m.nama}
                    </option>
                  ))}
                </Select>
              </Field>
              <Field label="Nama halaqah" petunjuk="Contoh: Tahsin Ahad Pagi">
                <Input name="nama" required />
              </Field>
            </FormAksi>
          </Card>
        )}
        <Card>
          <h2 className="mb-3 font-semibold">Tambah masjid</h2>
          <FormAksi aksi={tambahMasjid} tombol="Tambah masjid">
            <Field label="Nama masjid">
              <Input name="nama" required />
            </Field>
            <Field label="Alamat">
              <Input name="alamat" />
            </Field>
          </FormAksi>
        </Card>
      </div>
    </>
  );
}
