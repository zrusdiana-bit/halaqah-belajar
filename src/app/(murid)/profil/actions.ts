"use server";

import { revalidatePath } from "next/cache";
import { ambilSesi } from "@/lib/sesi";
import type { HasilAksi } from "@/components/FormAksi";

const teks = (f: FormData, k: string) => {
  const v = String(f.get(k) ?? "").trim();
  return v === "" ? null : v;
};

export async function simpanProfil(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase, user } = await ambilSesi();
  const nama = teks(form, "nama_lengkap");
  const jk = teks(form, "jenis_kelamin");
  const wa = teks(form, "no_wa");
  if (!nama) return { galat: "Nama lengkap wajib diisi" };
  if (jk !== "L" && jk !== "P") return { galat: "Pilih jenis kelamin" };
  if (!wa || !/^[0-9+\s-]{8,20}$/.test(wa)) return { galat: "Nomor WhatsApp tidak valid" };
  const { error } = await supabase
    .from("profiles")
    .update({
      nama_lengkap: nama,
      nama_panggilan: teks(form, "nama_panggilan"),
      jenis_kelamin: jk,
      tanggal_lahir: teks(form, "tanggal_lahir"),
      no_wa: wa,
      nama_wali: teks(form, "nama_wali"),
      no_wali: teks(form, "no_wali"),
      alamat: teks(form, "alamat"),
    })
    .eq("id", user.id);
  if (error) return { galat: "Gagal menyimpan. Silakan coba lagi." };
  revalidatePath("/", "layout");
  return { sukses: "Data diri tersimpan." };
}
