import Link from "next/link";
import { Card, Field, Input } from "@/components/ui";
import { FormAksi } from "@/components/FormAksi";
import { lupaSandi } from "../actions";

export const metadata = { title: "Lupa kata sandi — Halaqah Belajar" };

export default function HalamanLupaSandi() {
  return (
    <Card>
      <h1 className="mb-1 text-lg font-semibold">Lupa kata sandi</h1>
      <p className="mb-4 text-sm text-stone-600">Kami akan mengirim tautan untuk membuat kata sandi baru.</p>
      <FormAksi aksi={lupaSandi} tombol="Kirim tautan" sembunyikanSaatSukses>
        <Field label="Email">
          <Input name="email" type="email" autoComplete="email" required />
        </Field>
      </FormAksi>
      <p className="mt-4 text-center text-sm">
        <Link href="/masuk" className="text-hijau-700 underline">
          Kembali ke halaman masuk
        </Link>
      </p>
    </Card>
  );
}
