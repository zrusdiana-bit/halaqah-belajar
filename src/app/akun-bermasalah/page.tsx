import { Card } from "@/components/ui";
import { keluar } from "../(auth)/actions";

export const metadata = { title: "Akun belum siap — Halaqah Belajar" };

export default function AkunBermasalah() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-sm flex-col justify-center px-4 py-8">
      <Card>
        <h1 className="mb-2 text-lg font-semibold">Akun belum siap</h1>
        <p className="mb-4 text-sm text-stone-600">
          Akun Anda sudah terdaftar, tetapi data profilnya belum tersedia di database. Mohon hubungi Ustadz.
        </p>
        <form action={keluar}>
          <button className="text-sm text-hijau-700 underline">Keluar</button>
        </form>
      </Card>
    </main>
  );
}
