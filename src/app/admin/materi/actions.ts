"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { wajibAdmin } from "@/lib/sesi";
import type { HasilAksi } from "@/components/FormAksi";

const teks = (f: FormData, k: string) => String(f.get(k) ?? "").trim();

function dataMateri(form: FormData) {
  return {
    judul: teks(form, "judul"),
    tanggal: teks(form, "tanggal"),
    ringkasan: teks(form, "ringkasan") || null,
    tautan_media: teks(form, "tautan_media") || null,
  };
}

function cekTautan(t: string | null) {
  return !t || /^https?:\/\//.test(t);
}

export async function simpanMateri(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const d = dataMateri(form);
  const pdf_path = teks(form, "pdf_path");
  if (!d.judul || !d.tanggal) return { galat: "Judul dan tanggal wajib diisi" };
  if (!cekTautan(d.tautan_media)) return { galat: "Tautan audio/video harus diawali https://" };

  if (id) {
    const ubah = { ...d, ...(pdf_path ? { pdf_path } : {}) };
    const { error } = await supabase.from("materi").update(ubah).eq("id", id);
    if (error) return { galat: "Gagal menyimpan materi." };
    revalidatePath("/admin/materi", "layout");
    return { sukses: "Materi tersimpan." };
  }
  const halaqah_id = teks(form, "halaqah_id");
  const { data, error } = await supabase
    .from("materi")
    .insert({ ...d, halaqah_id, pdf_path: pdf_path || null })
    .select("id")
    .single();
  if (error || !data) return { galat: "Gagal menyimpan materi." };
  redirect(`/admin/materi/${data.id}`);
}

export async function hapusPDF(form: FormData) {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const { data } = await supabase.from("materi").select("pdf_path").eq("id", id).single();
  if (data?.pdf_path) await supabase.storage.from("materi").remove([data.pdf_path]);
  await supabase.from("materi").update({ pdf_path: null }).eq("id", id);
  revalidatePath(`/admin/materi/${id}`);
}

export async function hapusMateri(form: FormData) {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const { data } = await supabase.from("materi").select("pdf_path").eq("id", id).single();
  if (data?.pdf_path) await supabase.storage.from("materi").remove([data.pdf_path]);
  await supabase.from("materi").delete().eq("id", id);
  redirect("/admin/materi");
}
