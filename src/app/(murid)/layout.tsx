import { redirect } from "next/navigation";
import { ambilSesi } from "@/lib/sesi";
import { Kepala } from "@/components/Kepala";
import { Navigasi } from "@/components/Navigasi";

const TAUTAN = [
  { href: "/beranda", label: "Beranda", ikon: "🏠" },
  { href: "/materi", label: "Materi", ikon: "📚" },
  { href: "/nilai", label: "Nilai", ikon: "⭐" },
  { href: "/murajaah", label: "Murajaah", ikon: "🕌" },
  { href: "/profil", label: "Profil", ikon: "👤" },
];

export default async function LayoutMurid({ children }: { children: React.ReactNode }) {
  const { profil } = await ambilSesi();
  if (profil.role === "admin") redirect("/admin");
  return (
    <>
      <Kepala nama={profil.nama_panggilan || profil.nama_lengkap} beranda="/beranda" />
      <div className="mx-auto max-w-3xl px-4 pt-2 max-md:hidden">
        <Navigasi tautan={TAUTAN} />
      </div>
      <main className="mx-auto max-w-3xl px-4 py-4 pb-24 md:pb-8">{children}</main>
      <div className="md:hidden">
        <Navigasi tautan={TAUTAN} />
      </div>
    </>
  );
}
