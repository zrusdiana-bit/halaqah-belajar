import Link from "next/link";
import { Card, Input, Judul } from "@/components/ui";
import { PilihHalaqah } from "@/components/PilihHalaqah";
import { RingkasMurajaah, type Murajaah } from "@/components/BarisMurajaah";
import { wajibAdmin } from "@/lib/sesi";
import { simakMurajaah } from "./actions";

export const metadata = { title: "Murajaah murid — Admin" };

export default async function MurajaahAdmin({ searchParams }: { searchParams: Promise<{ h?: string; semua?: string }> }) {
  const { h, semua } = await searchParams;
  const { supabase } = await wajibAdmin();

  let q = supabase
    .from("murajaah")
    .select("*, profiles!inner(nama_lengkap, anggota_halaqah!inner(halaqah_id))")
    .order("tanggal", { ascending: false })
    .limit(100);
  if (h) q = q.eq("profiles.anggota_halaqah.halaqah_id", h);
  if (!semua) q = q.eq("disimak", false);
  const { data } = await q.returns<(Murajaah & { profiles: { nama_lengkap: string } })[]>();
  const param = (s: boolean) => `?${new URLSearchParams({ ...(h ? { h } : {}), ...(s ? { semua: "1" } : {}) })}`;

  return (
    <>
      <Judul sub="Tandai setoran yang sudah Ustadz simak dan beri catatan">Murajaah murid</Judul>
      <PilihHalaqah supabase={supabase} terpilih={h} />
      <div className="mb-3 flex gap-4 text-sm">
        <Link href={param(false)} className={!semua ? "font-semibold text-hijau-700" : "text-stone-600 underline"}>
          Belum disimak
        </Link>
        <Link href={param(true)} className={semua ? "font-semibold text-hijau-700" : "text-stone-600 underline"}>
          Semua
        </Link>
      </div>
      <div className="space-y-2">
        {data?.map((m) => (
          <Card key={m.id}>
            <p className="mb-1 text-sm font-semibold text-hijau-800">{m.profiles.nama_lengkap}</p>
            <RingkasMurajaah m={m} />
            {!m.disimak && (
              <form action={simakMurajaah} className="mt-2 flex gap-2">
                <input type="hidden" name="id" value={m.id} />
                <Input name="catatan_ustadz" placeholder="Catatan (opsional)" />
                <button className="shrink-0 rounded-lg bg-hijau-700 px-3 text-sm text-white">✓ Disimak</button>
              </form>
            )}
          </Card>
        ))}
        {!data?.length && <p className="text-stone-600">Tidak ada catatan murajaah.</p>}
      </div>
    </>
  );
}
