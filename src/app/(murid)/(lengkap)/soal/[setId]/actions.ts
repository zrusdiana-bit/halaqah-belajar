"use server";

import { revalidatePath } from "next/cache";
import { ambilSesi, pesanGalatDb } from "@/lib/sesi";

export type HasilKirim = { galat?: string; benar?: number; total?: number; skor?: number };

export async function kirimJawaban(setId: string, jawaban: Record<string, number>): Promise<HasilKirim> {
  const { supabase } = await ambilSesi();
  const { data, error } = await supabase.rpc("kirim_jawaban", { p_soal_set_id: setId, p_jawaban: jawaban });
  if (error) return { galat: pesanGalatDb(error.message) };
  revalidatePath("/", "layout");
  return data?.[0] ?? { galat: "Terjadi kesalahan. Silakan coba lagi." };
}
