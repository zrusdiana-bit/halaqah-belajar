import type { SupabaseClient } from "@supabase/supabase-js";
import type { Jadwal } from "@/lib/jadwal";

export type HalaqahSaya = { id: string; nama: string; masjid: { nama: string }; jadwal: Jadwal[] };

/** Halaqah yang diikuti murid (RLS sudah membatasi ke halaqah miliknya). */
export async function ambilHalaqahSaya(supabase: SupabaseClient): Promise<HalaqahSaya[]> {
  const { data } = await supabase
    .from("halaqah")
    .select("id, nama, masjid(nama), jadwal(*)")
    .order("nama")
    .returns<HalaqahSaya[]>();
  return data ?? [];
}
