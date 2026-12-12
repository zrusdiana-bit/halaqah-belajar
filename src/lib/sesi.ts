import { cache } from "react";
import { redirect } from "next/navigation";
import { createServerClient } from "@/lib/supabase/server";

export type Profil = {
  id: string;
  role: "murid" | "admin";
  email: string | null;
  nama_lengkap: string;
  nama_panggilan: string | null;
  jenis_kelamin: "L" | "P" | null;
  tanggal_lahir: string | null;
  no_wa: string | null;
  nama_wali: string | null;
  no_wali: string | null;
  alamat: string | null;
};

/** Pengguna yang sedang masuk beserta profilnya; mengarahkan ke /masuk jika belum. */
export const ambilSesi = cache(async () => {
  const supabase = await createServerClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect("/masuk");
  const { data: profil, error } = await supabase.from("profiles").select("*").eq("id", user.id).maybeSingle<Profil>();
  if (!profil) {
    // Jangan arahkan ke /masuk: middleware akan memantulkan pengguna yang sudah masuk (putaran tanpa akhir).
    console.error("profil tidak ditemukan:", user.id, error?.code, error?.message);
    redirect("/akun-bermasalah");
  }
  return { supabase, user, profil };
});

export function profilLengkap(p: Profil) {
  return Boolean(p.nama_lengkap.trim() && p.jenis_kelamin && p.no_wa?.trim());
}

export async function wajibAdmin() {
  const sesi = await ambilSesi();
  if (sesi.profil.role !== "admin") redirect("/beranda");
  return sesi;
}

/** Ubah galat dari fungsi database menjadi kalimat untuk pengguna. */
export function pesanGalatDb(pesan: string | undefined): string {
  const peta: Record<string, string> = {
    KODE_TIDAK_DITEMUKAN: "Kode halaqah tidak ditemukan. Tanyakan kode kepada Ustadz.",
    BELUM_DIBUKA: "Soal ini belum dibuka.",
    SUDAH_DITUTUP: "Waktu mengerjakan soal ini sudah habis.",
    SUDAH_DIKERJAKAN: "Anda sudah mengerjakan soal ini.",
    BUKAN_ANGGOTA: "Anda bukan anggota halaqah ini.",
    SOAL_KOSONG: "Soal ini belum berisi pertanyaan.",
    AYAT_TIDAK_VALID: "Rentang ayat tidak valid.",
  };
  const kunci = Object.keys(peta).find((k) => pesan?.includes(k));
  return kunci ? peta[kunci] : "Terjadi kesalahan. Silakan coba lagi.";
}
