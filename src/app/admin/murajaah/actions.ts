"use server";

import { revalidatePath } from "next/cache";
import { wajibAdmin } from "@/lib/sesi";

export async function simakMurajaah(form: FormData) {
  const { supabase } = await wajibAdmin();
  const catatan = String(form.get("catatan_ustadz") ?? "").trim();
  await supabase
    .from("murajaah")
    .update({ disimak: true, catatan_ustadz: catatan || null })
    .eq("id", String(form.get("id")));
  revalidatePath("/admin/murajaah");
}
