import { Card, Field, Input } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { aturSandi } from "../(auth)/actions";

export const metadata = { title: "Atur kata sandi — Halaqah Belajar" };

export default function HalamanAturSandi() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-sm flex-col justify-center px-4 py-8">
      <Card>
        <h1 className="mb-4 text-lg font-semibold">Buat kata sandi baru</h1>
        <FormAksi aksi={aturSandi} tombol="Simpan kata sandi">
          <Field label="Kata sandi baru" petunjuk="Minimal 8 karakter">
            <Input name="sandi" type="password" autoComplete="new-password" minLength={8} required />
          </Field>
          <Field label="Ulangi kata sandi baru">
            <Input name="ulangi" type="password" autoComplete="new-password" minLength={8} required />
          </Field>
        </FormAksi>
      </Card>
    </main>
  );
}
