import type { SupabaseClient } from "@supabase/supabase-js";
import { Select } from "@/components/ui";

/** Penyaring halaqah (GET form) untuk halaman admin. */
export async function PilihHalaqah({
  supabase,
  terpilih,
  semua = true,
}: {
  supabase: SupabaseClient;
  terpilih?: string;
  semua?: boolean;
}) {
  const { data } = await supabase
    .from("halaqah")
    .select("id, nama, masjid(nama)")
    .order("nama")
    .returns<{ id: string; nama: string; masjid: { nama: string } }[]>();
  return (
    <form className="mb-4 flex gap-2">
      <Select name="h" defaultValue={terpilih ?? ""} className="flex-1">
        {semua && <option value="">Semua halaqah</option>}
        {!semua && !terpilih && <option value="">Pilih halaqah…</option>}
        {data?.map((h) => (
          <option key={h.id} value={h.id}>
            {h.nama} — {h.masjid.nama}
          </option>
        ))}
      </Select>
      <button className="rounded-lg border border-hijau-700 px-4 text-hijau-800">Tampilkan</button>
    </form>
  );
}
