import Link from "next/link";
import { Alert, Card, Field, Input } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { masuk } from "../actions";

export const metadata = { title: "Masuk — Halaqah Belajar" };

export default async function HalamanMasuk({ searchParams }: { searchParams: Promise<{ lanjut?: string; galat?: string }> }) {
  const { lanjut, galat } = await searchParams;
  return (
    <Card>
      <h1 className="mb-4 text-lg font-semibold">Masuk</h1>
      {galat === "tautan" && (
        <div className="mb-4">
          <Alert jenis="galat">Tautan sudah kedaluwarsa atau tidak valid. Silakan coba lagi.</Alert>
        </div>
      )}
      <FormAksi aksi={masuk} tombol="Masuk">
        <input type="hidden" name="lanjut" value={lanjut ?? "/beranda"} />
        <Field label="Email">
          <Input name="email" type="email" autoComplete="email" required />
        </Field>
        <Field label="Kata sandi">
          <Input name="sandi" type="password" autoComplete="current-password" required />
        </Field>
      </FormAksi>
      <div className="mt-4 flex justify-between text-sm">
        <Link href="/lupa-sandi" className="text-hijau-700 underline">
          Lupa kata sandi?
        </Link>
        <Link href="/daftar" className="text-hijau-700 underline">
          Daftar akun baru
        </Link>
      </div>
    </Card>
  );
}
