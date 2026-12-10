import Link from "next/link";
import { keluar } from "@/app/(auth)/actions";

export function Kepala({ nama, beranda, label }: { nama: string; beranda: string; label?: string }) {
  return (
    <header className="bg-hijau-800 text-white">
      <div className="mx-auto flex max-w-3xl items-center justify-between px-4 py-3">
        <Link href={beranda} className="font-bold">
          📖 Halaqah Belajar{label && <span className="ml-2 rounded bg-white/20 px-1.5 py-0.5 text-xs">{label}</span>}
        </Link>
        <div className="flex items-center gap-3 text-sm">
          <span className="hidden sm:inline">{nama}</span>
          <form action={keluar}>
            <button className="rounded border border-white/40 px-2 py-1">Keluar</button>
          </form>
        </div>
      </div>
    </header>
  );
}
