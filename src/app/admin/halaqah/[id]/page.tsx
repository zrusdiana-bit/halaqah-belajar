import Link from "next/link";
import { notFound } from "next/navigation";
import { Button, Card, Field, Input, Judul, Tabel } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { wajibAdmin } from "@/lib/sesi";
import { gantiKode, hapusHalaqah, keluarkanMurid, ubahHalaqah } from "../../actions";
import { JadwalHalaqah } from "./JadwalHalaqah";

type Detail = {
  id: string;
  nama: string;
  kode: string;
  masjid: { nama: string };
  anggota_halaqah: { bergabung_pada: string; profiles: { id: string; nama_lengkap: string; no_wa: string | null } }[];
};

export default async function DetailHalaqah({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { supabase } = await wajibAdmin();
  const { data: h } = await supabase
    .from("halaqah")
    .select("id, nama, kode, masjid(nama), anggota_halaqah(bergabung_pada, profiles(id, nama_lengkap, no_wa))")
    .eq("id", id)
    .single<Detail>();
  if (!h) notFound();
  const anggota = [...h.anggota_halaqah].sort((a, b) => a.profiles.nama_lengkap.localeCompare(b.profiles.nama_lengkap));

  return (
    <>
      <Link href="/admin/masjid" className="text-sm text-hijau-700 underline">
        ← Semua halaqah
      </Link>
      <Judul sub={h.masjid.nama}>{h.nama}</Judul>

      <div className="grid gap-4 md:grid-cols-2">
        <Card>
          <p className="text-sm text-stone-600">Kode untuk murid</p>
          <p className="my-1 font-mono text-3xl font-bold tracking-[0.3em] text-hijau-800">{h.kode}</p>
          <p className="mb-3 text-xs text-stone-500">
            Bagikan kode ini di kelas. Murid memasukkannya setelah mendaftar. Ganti kode jika tersebar ke orang yang tidak
            berhak; murid yang sudah bergabung tidak terpengaruh.
          </p>
          <form action={gantiKode}>
            <input type="hidden" name="id" value={h.id} />
            <Button varian="kedua">Buat kode baru</Button>
          </form>
        </Card>
        <Card>
          <FormAksi aksi={ubahHalaqah} tombol="Simpan nama">
            <input type="hidden" name="id" value={h.id} />
            <Field label="Nama halaqah">
              <Input name="nama" defaultValue={h.nama} required />
            </Field>
          </FormAksi>
        </Card>
      </div>

      <JadwalHalaqah halaqahId={h.id} />

      <h2 className="mt-6 mb-2 font-semibold">Murid ({anggota.length})</h2>
      <Tabel kepala={["Nama", "WhatsApp", ""]}>
        {anggota.map((a) => (
          <tr key={a.profiles.id}>
            <td className="px-3 py-2">{a.profiles.nama_lengkap || "(belum mengisi nama)"}</td>
            <td className="px-3 py-2">{a.profiles.no_wa}</td>
            <td className="px-3 py-2 text-right">
              <form action={keluarkanMurid}>
                <input type="hidden" name="halaqah_id" value={h.id} />
                <input type="hidden" name="murid_id" value={a.profiles.id} />
                <button className="text-xs text-red-600 underline">Keluarkan</button>
              </form>
            </td>
          </tr>
        ))}
        {anggota.length === 0 && (
          <tr>
            <td colSpan={3} className="px-3 py-4 text-center text-stone-500">
              Belum ada murid. Bagikan kode di atas.
            </td>
          </tr>
        )}
      </Tabel>

      <details className="mt-8">
        <summary className="cursor-pointer text-sm text-red-700">Hapus halaqah</summary>
        <form action={hapusHalaqah} className="mt-2">
          <input type="hidden" name="id" value={h.id} />
          <p className="mb-2 text-sm">Semua jadwal, materi, soal, dan nilai di halaqah ini ikut terhapus dan tidak bisa dikembalikan.</p>
          <Button varian="bahaya">Ya, hapus halaqah ini</Button>
        </form>
      </details>
    </>
  );
}
