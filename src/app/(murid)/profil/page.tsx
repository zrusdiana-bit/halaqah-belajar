import Link from "next/link";
import { Alert, Card, Field, Input, Judul, Select, Textarea } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { ambilSesi, profilLengkap } from "@/lib/sesi";
import { simpanProfil } from "./actions";

export const metadata = { title: "Profil — Halaqah Belajar" };

export default async function HalamanProfil({ searchParams }: { searchParams: Promise<{ lengkapi?: string }> }) {
  const { profil, supabase } = await ambilSesi();
  const { lengkapi } = await searchParams;
  const { data: halaqah } = await supabase
    .from("anggota_halaqah")
    .select("halaqah(nama, masjid(nama))")
    .eq("murid_id", profil.id)
    .returns<{ halaqah: { nama: string; masjid: { nama: string } } }[]>();

  return (
    <>
      <Judul sub={profil.email}>Data diri</Judul>
      {lengkapi && !profilLengkap(profil) && (
        <div className="mb-4">
          <Alert>Assalamu&apos;alaikum! Silakan lengkapi data diri Anda terlebih dahulu.</Alert>
        </div>
      )}
      <Card className="mb-4">
        <FormAksi aksi={simpanProfil} tombol="Simpan data diri">
          <Field label="Nama lengkap *">
            <Input name="nama_lengkap" defaultValue={profil.nama_lengkap} required />
          </Field>
          <Field label="Nama panggilan">
            <Input name="nama_panggilan" defaultValue={profil.nama_panggilan ?? ""} />
          </Field>
          <Field label="Jenis kelamin *">
            <Select name="jenis_kelamin" defaultValue={profil.jenis_kelamin ?? ""} required>
              <option value="" disabled>
                Pilih…
              </option>
              <option value="L">Laki-laki</option>
              <option value="P">Perempuan</option>
            </Select>
          </Field>
          <Field label="Tanggal lahir">
            <Input name="tanggal_lahir" type="date" defaultValue={profil.tanggal_lahir ?? ""} />
          </Field>
          <Field label="Nomor WhatsApp *">
            <Input name="no_wa" type="tel" inputMode="tel" defaultValue={profil.no_wa ?? ""} required />
          </Field>
          <Field label="Nama wali" petunjuk="Untuk murid yang masih anak-anak">
            <Input name="nama_wali" defaultValue={profil.nama_wali ?? ""} />
          </Field>
          <Field label="Nomor WhatsApp wali">
            <Input name="no_wali" type="tel" inputMode="tel" defaultValue={profil.no_wali ?? ""} />
          </Field>
          <Field label="Alamat singkat">
            <Textarea name="alamat" rows={2} defaultValue={profil.alamat ?? ""} />
          </Field>
        </FormAksi>
      </Card>
      <Card>
        <h2 className="mb-2 font-semibold">Halaqah yang saya ikuti</h2>
        {halaqah && halaqah.length > 0 ? (
          <ul className="mb-3 list-inside list-disc text-sm">
            {halaqah.map((h, i) => (
              <li key={i}>
                {h.halaqah.nama} — {h.halaqah.masjid.nama}
              </li>
            ))}
          </ul>
        ) : (
          <p className="mb-3 text-sm text-stone-600">Belum bergabung ke halaqah mana pun.</p>
        )}
        <Link href="/gabung" className="text-sm font-medium text-hijau-700 underline">
          + Gabung halaqah dengan kode
        </Link>
      </Card>
    </>
  );
}
