import Link from "next/link";
import { Card, Judul } from "@/components/ui";
import { wajibAdmin } from "@/lib/sesi";

export const metadata = { title: "Admin — Halaqah Belajar" };

export default async function Dasbor() {
  const { supabase } = await wajibAdmin();
  const hitung = async (t: string, f?: (q: any) => any) => { // eslint-disable-line @typescript-eslint/no-explicit-any
    let q = supabase.from(t).select("*", { count: "exact", head: true });
    if (f) q = f(q);
    return (await q).count ?? 0;
  };
  const [murid, halaqah, materi, belumDisimak] = await Promise.all([
    hitung("profiles", (q) => q.eq("role", "murid")),
    hitung("halaqah"),
    hitung("materi"),
    hitung("murajaah", (q) => q.eq("disimak", false)),
  ]);
  const kotak = [
    { label: "Murid", nilai: murid, href: "/admin/murid" },
    { label: "Halaqah", nilai: halaqah, href: "/admin/masjid" },
    { label: "Materi", nilai: materi, href: "/admin/materi" },
    { label: "Murajaah belum disimak", nilai: belumDisimak, href: "/admin/murajaah" },
  ];
  return (
    <>
      <Judul sub="Ringkasan seluruh halaqah">Dasbor Ustadz</Judul>
      <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
        {kotak.map((k) => (
          <Link key={k.label} href={k.href}>
            <Card className="h-full hover:border-hijau-600">
              <p className="text-2xl font-bold text-hijau-800">{k.nilai}</p>
              <p className="text-sm text-stone-600">{k.label}</p>
            </Card>
          </Link>
        ))}
      </div>
    </>
  );
}
