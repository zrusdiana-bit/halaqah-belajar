import { wajibAdmin } from "@/lib/sesi";
import { Kepala } from "@/components/Kepala";
import { Navigasi } from "@/components/Navigasi";

const TAUTAN = [
  { href: "/admin/masjid", label: "Halaqah", ikon: "🕌" },
  { href: "/admin/murid", label: "Murid", ikon: "👥" },
  { href: "/admin/materi", label: "Materi", ikon: "📚" },
  { href: "/admin/nilai", label: "Nilai", ikon: "⭐" },
  { href: "/admin/murajaah", label: "Murajaah", ikon: "📖" },
];

export default async function LayoutAdmin({ children }: { children: React.ReactNode }) {
  const { profil } = await wajibAdmin();
  return (
    <>
      <Kepala nama={profil.nama_panggilan || profil.nama_lengkap} beranda="/admin" label="Ustadz" />
      <div className="mx-auto max-w-5xl px-4 pt-2 max-md:hidden">
        <Navigasi tautan={TAUTAN} />
      </div>
      <main className="mx-auto max-w-5xl px-4 py-4 pb-24 md:pb-8">{children}</main>
      <div className="md:hidden">
        <Navigasi tautan={TAUTAN} />
      </div>
    </>
  );
}
