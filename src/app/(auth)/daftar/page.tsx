import Link from "next/link";
import { Card, Field, Input } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { daftar } from "../actions";

export const metadata = { title: "Daftar — Halaqah Belajar" };

export default function HalamanDaftar() {
  return (
    <Card>
      <h1 className="mb-1 text-lg font-semibold">Daftar akun murid</h1>
      <p className="mb-4 text-sm text-stone-600">Setelah mendaftar, masukkan kode halaqah yang diberikan Ustadz.</p>
      <FormAksi aksi={daftar} tombol="Daftar" sembunyikanSaatSukses>
        <Field label="Nama lengkap">
          <Input name="nama" autoComplete="name" required />
        </Field>
        <Field label="Email">
          <Input name="email" type="email" autoComplete="email" required />
        </Field>
        <Field label="Kata sandi" petunjuk="Minimal 8 karakter">
          <Input name="sandi" type="password" autoComplete="new-password" minLength={8} required />
        </Field>
        <Field label="Ulangi kata sandi">
          <Input name="ulangi" type="password" autoComplete="new-password" minLength={8} required />
        </Field>
      </FormAksi>
      <p className="mt-4 text-center text-sm">
        Sudah punya akun?{" "}
        <Link href="/masuk" className="text-hijau-700 underline">
          Masuk
        </Link>
      </p>
    </Card>
  );
}
