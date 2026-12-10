"use server";

import { revalidatePath } from "next/cache";
import { ambilSesi, pesanGalatDb } from "@/lib/sesi";
import { validasiRentang } from "@/lib/quran";
import type { HasilAksi } from "@/components/FormAksi";

export async function catatMurajaah(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase, user } = await ambilSesi();
  const surat = Number(form.get("surat"));
  const dari = Number(form.get("ayat_dari"));
  const sampai = Number(form.get("ayat_sampai"));
  const galat = validasiRentang(surat, dari, sampai);
  if (galat) return { galat };
  const jenis = String(form.get("jenis"));
  const penilaian = String(form.get("penilaian"));
  const tanggal = String(form.get("tanggal") ?? "");
  if (!tanggal) return { galat: "Isi tanggal setoran" };
  const { error } = await supabase.from("murajaah").insert({
    murid_id: user.id,
    tanggal,
    surat,
    ayat_dari: dari,
    ayat_sampai: sampai,
    jenis,
    penilaian,
  });
  if (error) return { galat: pesanGalatDb(error.message) };
  revalidatePath("/murajaah");
  return { sukses: "Setoran tercatat. Barakallahu fiik!" };
}

export async function hapusMurajaah(form: FormData) {
  const { supabase } = await ambilSesi();
  await supabase.from("murajaah").delete().eq("id", String(form.get("id"))).eq("disimak", false);
  revalidatePath("/murajaah");
}
