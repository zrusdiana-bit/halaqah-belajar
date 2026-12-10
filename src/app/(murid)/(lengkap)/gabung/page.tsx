import Link from "next/link";
import { Card, Field, Input, Judul } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { gabung } from "./actions";

export const metadata = { title: "Gabung halaqah — Halaqah Belajar" };

export default function HalamanGabung() {
  return (
    <>
      <Judul sub="Masukkan kode 6 huruf yang diberikan Ustadz di kelas.">Gabung halaqah</Judul>
      <Card>
        <FormAksi aksi={gabung} tombol="Gabung">
          <Field label="Kode halaqah">
            <Input
              name="kode"
              autoComplete="off"
              autoCapitalize="characters"
              placeholder="Contoh: AB3K7M"
              className="text-center font-mono text-xl tracking-widest uppercase"
              required
            />
          </Field>
        </FormAksi>
        <p className="mt-4 text-center text-sm">
          <Link href="/beranda" className="text-hijau-700 underline">
            Kembali ke beranda
          </Link>
        </p>
      </Card>
    </>
  );
}
