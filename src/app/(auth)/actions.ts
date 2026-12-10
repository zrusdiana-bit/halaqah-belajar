"use server";

import { redirect } from "next/navigation";
import { headers } from "next/headers";
import { createServerClient } from "@/lib/supabase/server";
import { terjemahkanGalat, validasiDaftar } from "@/lib/auth";

export type HasilForm = { galat?: string; sukses?: string } | undefined;

function tujuanAman(lanjut: FormDataEntryValue | null): string {
  const s = typeof lanjut === "string" ? lanjut : "";
  return s.startsWith("/") && !s.startsWith("//") ? s : "/beranda";
}

async function alamatSitus() {
  if (process.env.NEXT_PUBLIC_SITE_URL) return process.env.NEXT_PUBLIC_SITE_URL;
  const h = await headers();
  return `${h.get("x-forwarded-proto") ?? "https"}://${h.get("host")}`;
}

export async function masuk(_: HasilForm, form: FormData): Promise<HasilForm> {
  const supabase = await createServerClient();
  const { error } = await supabase.auth.signInWithPassword({
    email: String(form.get("email") ?? "").trim(),
    password: String(form.get("sandi") ?? ""),
  });
  if (error) return { galat: terjemahkanGalat(error.message) };
  redirect(tujuanAman(form.get("lanjut")));
}

export async function daftar(_: HasilForm, form: FormData): Promise<HasilForm> {
  const d = {
    nama: String(form.get("nama") ?? ""),
    email: String(form.get("email") ?? ""),
    sandi: String(form.get("sandi") ?? ""),
    ulangi: String(form.get("ulangi") ?? ""),
  };
  const galat = validasiDaftar(d);
  if (galat) return { galat };
  const supabase = await createServerClient();
  const { data, error } = await supabase.auth.signUp({
    email: d.email.trim(),
    password: d.sandi,
    options: {
      data: { nama_lengkap: d.nama.trim() },
      emailRedirectTo: `${await alamatSitus()}/auth/konfirmasi?lanjut=/profil`,
    },
  });
  if (error) return { galat: terjemahkanGalat(error.message) };
  if (!data.session) {
    return { sukses: "Pendaftaran berhasil. Periksa email Anda untuk mengonfirmasi akun, lalu masuk." };
  }
  redirect("/profil");
}

export async function lupaSandi(_: HasilForm, form: FormData): Promise<HasilForm> {
  const supabase = await createServerClient();
  const { error } = await supabase.auth.resetPasswordForEmail(String(form.get("email") ?? "").trim(), {
    redirectTo: `${await alamatSitus()}/auth/konfirmasi?lanjut=/atur-sandi`,
  });
  if (error) return { galat: terjemahkanGalat(error.message) };
  return { sukses: "Jika email terdaftar, tautan untuk mengatur ulang kata sandi sudah dikirim. Periksa juga folder spam." };
}

export async function aturSandi(_: HasilForm, form: FormData): Promise<HasilForm> {
  const sandi = String(form.get("sandi") ?? "");
  if (sandi.length < 8) return { galat: "Kata sandi minimal 8 karakter" };
  if (sandi !== String(form.get("ulangi") ?? "")) return { galat: "Ulangi kata sandi tidak sama" };
  const supabase = await createServerClient();
  const { error } = await supabase.auth.updateUser({ password: sandi });
  if (error) return { galat: terjemahkanGalat(error.message) };
  redirect("/beranda");
}

export async function keluar() {
  const supabase = await createServerClient();
  await supabase.auth.signOut();
  redirect("/masuk");
}
