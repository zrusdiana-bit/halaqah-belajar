"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { wajibAdmin } from "@/lib/sesi";
import type { HasilAksi } from "@/components/FormAksi";

const teks = (f: FormData, k: string) => String(f.get(k) ?? "").trim();

export async function tambahMasjid(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const nama = teks(form, "nama");
  if (!nama) return { galat: "Nama masjid wajib diisi" };
  const { error } = await supabase.from("masjid").insert({ nama, alamat: teks(form, "alamat") || null });
  if (error) return { galat: "Gagal menyimpan masjid." };
  revalidatePath("/admin", "layout");
  return { sukses: `${nama} ditambahkan.` };
}

export async function tambahHalaqah(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const nama = teks(form, "nama");
  const masjid_id = teks(form, "masjid_id");
  if (!nama) return { galat: "Nama halaqah wajib diisi" };
  const { data, error } = await supabase.from("halaqah").insert({ nama, masjid_id }).select("id").single();
  if (error || !data) return { galat: "Gagal menyimpan halaqah." };
  redirect(`/admin/halaqah/${data.id}`);
}

export async function ubahHalaqah(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const nama = teks(form, "nama");
  if (!nama) return { galat: "Nama halaqah wajib diisi" };
  const { error } = await supabase.from("halaqah").update({ nama }).eq("id", id);
  if (error) return { galat: "Gagal menyimpan." };
  revalidatePath("/admin", "layout");
  return { sukses: "Tersimpan." };
}

export async function gantiKode(form: FormData) {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const { data: kode } = await supabase.rpc("buat_kode_halaqah");
  await supabase.from("halaqah").update({ kode }).eq("id", id);
  revalidatePath(`/admin/halaqah/${id}`);
}

export async function keluarkanMurid(form: FormData) {
  const { supabase } = await wajibAdmin();
  const halaqah_id = teks(form, "halaqah_id");
  await supabase.from("anggota_halaqah").delete().match({ halaqah_id, murid_id: teks(form, "murid_id") });
  revalidatePath(`/admin/halaqah/${halaqah_id}`);
}

export async function hapusHalaqah(form: FormData) {
  const { supabase } = await wajibAdmin();
  await supabase.from("halaqah").delete().eq("id", teks(form, "id"));
  redirect("/admin/masjid");
}
