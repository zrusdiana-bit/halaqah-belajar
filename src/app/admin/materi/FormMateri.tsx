"use client";

import { useActionState, useState } from "react";
import { Alert, Button, Field, Input, Textarea } from "@/components/ui";
import { createBrowserClient } from "@/lib/supabase/client";
import { validasiPDF } from "@/lib/media";
import type { HasilAksi } from "@/components/FormAksi";

type Materi = { id?: string; judul?: string; tanggal?: string; ringkasan?: string | null; tautan_media?: string | null };

/** PDF diunggah langsung dari browser ke Supabase Storage, lalu form disimpan. */
export function FormMateri({
  aksi,
  halaqahId,
  materi = {},
  tombol,
}: {
  aksi: (s: HasilAksi, f: FormData) => Promise<HasilAksi>;
  halaqahId: string;
  materi?: Materi;
  tombol: string;
}) {
  const [hasil, kirim, menunggu] = useActionState(aksi, undefined);
  const [galatUnggah, setGalatUnggah] = useState<string | null>(null);
  const [mengunggah, setMengunggah] = useState(false);

  async function saatKirim(form: FormData) {
    setGalatUnggah(null);
    const berkas = form.get("pdf") as File | null;
    form.delete("pdf");
    if (berkas && berkas.size > 0) {
      const galat = validasiPDF(berkas);
      if (galat) return setGalatUnggah(galat);
      setMengunggah(true);
      const path = `${halaqahId}/${crypto.randomUUID()}.pdf`;
      const { error } = await createBrowserClient().storage.from("materi").upload(path, berkas, {
        contentType: "application/pdf",
      });
      setMengunggah(false);
      if (error) return setGalatUnggah(`Gagal mengunggah PDF (${error.message}). Periksa koneksi lalu coba lagi.`);
      form.set("pdf_path", path);
    }
    kirim(form);
  }

  const galat = galatUnggah ?? hasil?.galat;
  return (
    <form action={saatKirim} className="space-y-4">
      {galat && <Alert jenis="galat">{galat}</Alert>}
      {hasil?.sukses && <Alert jenis="sukses">{hasil.sukses}</Alert>}
      {materi.id && <input type="hidden" name="id" value={materi.id} />}
      <input type="hidden" name="halaqah_id" value={halaqahId} />
      <Field label="Judul materi">
        <Input name="judul" defaultValue={materi.judul} required />
      </Field>
      <Field label="Tanggal kajian">
        <Input name="tanggal" type="date" defaultValue={materi.tanggal ?? new Date().toISOString().slice(0, 10)} required />
      </Field>
      <Field label="Ringkasan / catatan">
        <Textarea name="ringkasan" rows={5} defaultValue={materi.ringkasan ?? ""} />
      </Field>
      <Field label="Tautan audio/video" petunjuk="YouTube atau Google Drive (opsional)">
        <Input name="tautan_media" type="url" defaultValue={materi.tautan_media ?? ""} placeholder="https://" />
      </Field>
      <Field label={materi.id ? "Ganti/tambah PDF" : "Lampiran PDF"} petunjuk="Opsional, maksimal 10 MB">
        <Input name="pdf" type="file" accept="application/pdf" />
      </Field>
      <Button type="submit" disabled={menunggu || mengunggah} className="w-full">
        {mengunggah ? "Mengunggah PDF…" : menunggu ? "Menyimpan…" : tombol}
      </Button>
    </form>
  );
}
