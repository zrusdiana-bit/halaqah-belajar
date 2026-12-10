import type { NextRequest } from "next/server";
import { wajibAdmin } from "@/lib/sesi";
import { keCSV, responsCSV } from "@/lib/csv";
import { ambilMurid, KOLOM_MURID } from "../data";

export async function GET(request: NextRequest) {
  const { supabase } = await wajibAdmin();
  const murid = await ambilMurid(supabase, request.nextUrl.searchParams.get("h") || undefined);
  return responsCSV("data-murid.csv", keCSV(murid, KOLOM_MURID));
}
