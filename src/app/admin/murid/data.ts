import type { SupabaseClient } from "@supabase/supabase-js";

export type BarisMurid = {
  id: string;
  nama_lengkap: string;
  nama_panggilan: string | null;
  email: string | null;
  jenis_kelamin: string | null;
  tanggal_lahir: string | null;
  no_wa: string | null;
  nama_wali: string | null;
  no_wali: string | null;
  alamat: string | null;
  halaqah: string;
};

export async function ambilMurid(supabase: SupabaseClient, halaqahId?: string): Promise<BarisMurid[]> {
  let q = supabase
    .from("profiles")
    .select(
      "id, nama_lengkap, nama_panggilan, email, jenis_kelamin, tanggal_lahir, no_wa, nama_wali, no_wali, alamat, anggota_halaqah" +
        (halaqahId ? "!inner" : "") +
        "(halaqah_id, halaqah(nama, masjid(nama)))",
    )
    .eq("role", "murid")
    .order("nama_lengkap");
  if (halaqahId) q = q.eq("anggota_halaqah.halaqah_id", halaqahId);
  const { data } = await q.returns<(Omit<BarisMurid, "halaqah"> & { anggota_halaqah: { halaqah: { nama: string; masjid: { nama: string } } }[] })[]>();
  return (data ?? []).map(({ anggota_halaqah, ...m }) => ({
    ...m,
    halaqah: anggota_halaqah.map((a) => `${a.halaqah.nama} (${a.halaqah.masjid.nama})`).join(", "),
  }));
}

export const KOLOM_MURID = [
  { kunci: "nama_lengkap", judul: "Nama lengkap" },
  { kunci: "nama_panggilan", judul: "Panggilan" },
  { kunci: "jenis_kelamin", judul: "L/P" },
  { kunci: "tanggal_lahir", judul: "Tanggal lahir" },
  { kunci: "no_wa", judul: "WhatsApp" },
  { kunci: "email", judul: "Email" },
  { kunci: "nama_wali", judul: "Nama wali" },
  { kunci: "no_wali", judul: "WhatsApp wali" },
  { kunci: "alamat", judul: "Alamat" },
  { kunci: "halaqah", judul: "Halaqah" },
];
