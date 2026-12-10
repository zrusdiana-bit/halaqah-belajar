"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { wajibAdmin } from "@/lib/sesi";
import { validasiSoal } from "@/lib/soal";
import { wibKeISO } from "@/lib/waktu";
import type { HasilAksi } from "@/components/FormAksi";

const teks = (f: FormData, k: string) => String(f.get(k) ?? "").trim();

function bacaWaktu(form: FormData): { dibuka_pada: string; ditutup_pada: string } | string {
  const b = teks(form, "dibuka_pada");
  const t = teks(form, "ditutup_pada");
  if (!b || !t) return "Isi waktu dibuka dan ditutup";
  const dibuka_pada = wibKeISO(b);
  const ditutup_pada = wibKeISO(t);
  if (ditutup_pada <= dibuka_pada) return "Waktu ditutup harus setelah waktu dibuka";
  return { dibuka_pada, ditutup_pada };
}

async function sudahAdaJawaban(supabase: Awaited<ReturnType<typeof wajibAdmin>>["supabase"], setId: string) {
  const { count } = await supabase.from("jawaban").select("*", { count: "exact", head: true }).eq("soal_set_id", setId);
  return (count ?? 0) > 0;
}

export async function buatSoalSet(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const judul = teks(form, "judul");
  if (!judul) return { galat: "Judul wajib diisi" };
  const w = bacaWaktu(form);
  if (typeof w === "string") return { galat: w };
  const { data, error } = await supabase
    .from("soal_set")
    .insert({ materi_id: teks(form, "materi_id"), judul, ...w })
    .select("id")
    .single();
  if (error || !data) return { galat: "Gagal membuat set soal." };
  redirect(`/admin/soal/${data.id}`);
}

export async function ubahSoalSet(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const id = teks(form, "id");
  const judul = teks(form, "judul");
  if (!judul) return { galat: "Judul wajib diisi" };
  const w = bacaWaktu(form);
  if (typeof w === "string") return { galat: w };
  const { error } = await supabase.from("soal_set").update({ judul, ...w }).eq("id", id);
  if (error) return { galat: "Gagal menyimpan." };
  revalidatePath(`/admin/soal/${id}`);
  return { sukses: "Tersimpan." };
}

export async function tambahSoal(_: HasilAksi, form: FormData): Promise<HasilAksi> {
  const { supabase } = await wajibAdmin();
  const setId = teks(form, "soal_set_id");
  if (await sudahAdaJawaban(supabase, setId)) return { galat: "Soal tidak bisa diubah karena sudah ada murid yang mengerjakan." };
  const hasil = validasiSoal(
    teks(form, "pertanyaan"),
    [0, 1, 2, 3, 4].map((i) => String(form.get(`pilihan_${i}`) ?? "")),
    Number(form.get("kunci") ?? -1),
  );
  if (typeof hasil === "string") return { galat: hasil };
  const { data: akhir } = await supabase
    .from("soal")
    .select("urutan")
    .eq("soal_set_id", setId)
    .order("urutan", { ascending: false })
    .limit(1)
    .maybeSingle();
  const { error } = await supabase.from("soal").insert({ soal_set_id: setId, urutan: (akhir?.urutan ?? 0) + 1, ...hasil });
  if (error) return { galat: "Gagal menyimpan soal." };
  revalidatePath(`/admin/soal/${setId}`);
  return { sukses: "Soal ditambahkan." };
}

export async function hapusSoal(form: FormData) {
  const { supabase } = await wajibAdmin();
  const setId = teks(form, "soal_set_id");
  if (await sudahAdaJawaban(supabase, setId)) return;
  await supabase.from("soal").delete().eq("id", teks(form, "id"));
  revalidatePath(`/admin/soal/${setId}`);
}

export async function pindahSoal(form: FormData) {
  const { supabase } = await wajibAdmin();
  const setId = teks(form, "soal_set_id");
  const { data: soal } = await supabase.from("soal").select("id, urutan").eq("soal_set_id", setId).order("urutan");
  if (!soal) return;
  const i = soal.findIndex((s) => s.id === teks(form, "id"));
  const j = i + (teks(form, "arah") === "naik" ? -1 : 1);
  if (i < 0 || j < 0 || j >= soal.length) return;
  [soal[i], soal[j]] = [soal[j], soal[i]];
  await Promise.all(soal.map((s, k) => supabase.from("soal").update({ urutan: k + 1 }).eq("id", s.id)));
  revalidatePath(`/admin/soal/${setId}`);
}

export async function hapusSoalSet(form: FormData) {
  const { supabase } = await wajibAdmin();
  const materiId = teks(form, "materi_id");
  await supabase.from("soal_set").delete().eq("id", teks(form, "id"));
  redirect(`/admin/materi/${materiId}`);
}

export async function izinkanUlang(form: FormData) {
  const { supabase } = await wajibAdmin();
  const setId = teks(form, "soal_set_id");
  await supabase.from("jawaban").delete().match({ soal_set_id: setId, murid_id: teks(form, "murid_id") });
  revalidatePath(`/admin/soal/${setId}`);
}
