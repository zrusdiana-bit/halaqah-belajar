"use server";

import { revalidatePath } from "next/cache";
import { ambilSesi, pesanGalatDb } from "@/lib/sesi";
import { normalisasiKode } from "@/lib/kode";
import type { HasilAksi } from "@/components/FormAksi";

export async function gabung(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const kode = normalisasiKode(String(form.get("kode") ?? ""));
  if (kode.length !== 6) return { galat: "Kode halaqah terdiri dari 6 huruf/angka." };
  const { supabase } = await ambilSesi();
  const { data, error } = await supabase.rpc("gabung_halaqah", { p_kode: kode });
  if (error) return { galat: pesanGalatDb(error.message) };
  revalidatePath("/", "layout");
  const h = data?.[0];
  return { sukses: `Alhamdulillah, Anda sudah bergabung ke ${h?.nama} (${h?.masjid}).` };
}
