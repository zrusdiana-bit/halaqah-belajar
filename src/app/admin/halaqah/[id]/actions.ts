"use server";

import { revalidatePath } from "next/cache";
import { wajibAdmin } from "@/lib/sesi";
import type { HasilAksi } from "@/components/FormAksi";

const teks = (f: FormData, k: string) => String(f.get(k) ?? "").trim();

export async function tambahJadwal(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const halaqah_id = teks(form, "halaqah_id");
  const jam_mulai = teks(form, "jam_mulai");
  const jam_selesai = teks(form, "jam_selesai");
  if (!jam_mulai || !jam_selesai) return { galat: "Isi jam mulai dan selesai" };
  if (jam_selesai <= jam_mulai) return { galat: "Jam selesai harus setelah jam mulai" };
  const { error } = await supabase.from("jadwal").insert({
    halaqah_id,
    hari: Number(teks(form, "hari")),
    jam_mulai,
    jam_selesai,
    tema: teks(form, "tema") || null,
  });
  if (error) return { galat: "Gagal menyimpan jadwal." };
  revalidatePath(`/admin/halaqah/${halaqah_id}`);
  return { sukses: "Jadwal ditambahkan." };
}

export async function hapusJadwal(form: FormData) {
  const { supabase } = await wajibAdmin();
  await supabase.from("jadwal").delete().eq("id", teks(form, "id"));
  revalidatePath(`/admin/halaqah/${teks(form, "halaqah_id")}`);
}

export async function tambahPengumuman(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const halaqah_id = teks(form, "halaqah_id");
  const isi = teks(form, "isi");
  const berlaku_sampai = teks(form, "berlaku_sampai");
  if (!isi || !berlaku_sampai) return { galat: "Isi pengumuman dan tanggalnya" };
  const { error } = await supabase.from("pengumuman").insert({ halaqah_id, isi, berlaku_sampai });
  if (error) return { galat: "Gagal menyimpan pengumuman." };
  revalidatePath(`/admin/halaqah/${halaqah_id}`);
  return { sukses: "Pengumuman ditampilkan ke murid." };
}

export async function hapusPengumuman(form: FormData) {
  const { supabase } = await wajibAdmin();
  await supabase.from("pengumuman").delete().eq("id", teks(form, "id"));
  revalidatePath(`/admin/halaqah/${teks(form, "halaqah_id")}`);
}
