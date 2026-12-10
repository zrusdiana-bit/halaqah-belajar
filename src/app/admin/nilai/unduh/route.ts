import type { NextRequest } from "next/server";
import { wajibAdmin } from "@/lib/sesi";
import { keCSV, responsCSV } from "@/lib/csv";
import { ambilRekap } from "../data";

export async function GET(request: NextRequest) {
  const { supabase } = await wajibAdmin();
  const h = request.nextUrl.searchParams.get("h");
  if (!h) return new Response("Pilih halaqah", { status: 400 });
  const { set, baris } = await ambilRekap(supabase, h);
  const kolom = [
    { kunci: "nama", judul: "Nama" },
    ...set.map((s) => ({ kunci: s.id, judul: s.judul })),
    { kunci: "rata", judul: "Rata-rata" },
  ];
  const data = baris.map((b) => ({ nama: b.nama, ...b.skor, rata: b.rata }));
  return responsCSV("rekap-nilai.csv", keCSV(data, kolom));
}
