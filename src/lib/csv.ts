export type KolomCSV = { kunci: string; judul: string };

function sel(v: unknown): string {
  let s = v == null ? "" : String(v);
  if (/^[=+\-@]/.test(s)) s = "'" + s; // cegah rumus berbahaya di Excel
  return /[;"\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
}

/** CSV untuk Excel berbahasa Indonesia: BOM UTF-8, pemisah titik koma. */
export function keCSV(baris: Record<string, unknown>[], kolom: KolomCSV[]): string {
  const kepala = kolom.map((k) => sel(k.judul)).join(";");
  const isi = baris.map((b) => kolom.map((k) => sel(b[k.kunci])).join(";"));
  return "﻿" + [kepala, ...isi].join("\r\n");
}

export function responsCSV(namaBerkas: string, isi: string): Response {
  return new Response(isi, {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="${namaBerkas}"`,
    },
  });
}
