"use client";

import { useActionState, type ReactNode } from "react";
import { Alert, Button } from "@/components/ui";

export type HasilAksi = { galat?: string; sukses?: string } | undefined;

/** Form dengan pesan galat/sukses dan tombol yang menunggu saat dikirim. */
export function FormAksi({
  aksi,
  tombol,
  children,
  sembunyikanSaatSukses = false,
  className = "space-y-4",
}: {
  aksi: (s: HasilAksi, f: FormData) => Promise<HasilAksi>;
  tombol: string;
  children: ReactNode;
  sembunyikanSaatSukses?: boolean;
  className?: string;
}) {
  const [hasil, kirim, menunggu] = useActionState(aksi, undefined);
  if (hasil?.sukses && sembunyikanSaatSukses) return <Alert jenis="sukses">{hasil.sukses}</Alert>;
  return (
    <form action={kirim} className={className}>
      {hasil?.galat && <Alert jenis="galat">{hasil.galat}</Alert>}
      {hasil?.sukses && <Alert jenis="sukses">{hasil.sukses}</Alert>}
      {children}
      <Button type="submit" disabled={menunggu} className="w-full">
        {menunggu ? "Mohon tunggu…" : tombol}
      </Button>
    </form>
  );
}
