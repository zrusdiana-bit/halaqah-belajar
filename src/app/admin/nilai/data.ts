import type { SupabaseClient } from "@supabase/supabase-js";
import { buatRekap } from "@/lib/rekap";

export async function ambilRekap(supabase: SupabaseClient, halaqahId: string) {
  const [{ data: anggota }, { data: set }] = await Promise.all([
    supabase
      .from("anggota_halaqah")
      .select("profiles(id, nama_lengkap)")
      .eq("halaqah_id", halaqahId)
      .returns<{ profiles: { id: string; nama_lengkap: string } }[]>(),
    supabase
      .from("soal_set")
      .select("id, judul, ditutup_pada, materi!inner(halaqah_id)")
      .eq("materi.halaqah_id", halaqahId)
      .order("dibuka_pada")
      .returns<{ id: string; judul: string; ditutup_pada: string }[]>(),
  ]);
  const daftarSet = set ?? [];
  const { data: jawaban } = daftarSet.length
    ? await supabase.from("jawaban").select("murid_id, soal_set_id, skor").in("soal_set_id", daftarSet.map((s) => s.id))
    : { data: [] };
  const murid = (anggota ?? []).map((a) => a.profiles);
  return { set: daftarSet, baris: buatRekap(murid, daftarSet, jawaban ?? []) };
}
