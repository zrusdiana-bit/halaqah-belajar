import { redirect } from "next/navigation";
import { ambilSesi, profilLengkap } from "@/lib/sesi";

// Halaman di grup ini hanya bisa dibuka setelah data diri diisi.
export default async function LayoutWajibProfil({ children }: { children: React.ReactNode }) {
  const { profil } = await ambilSesi();
  if (!profilLengkap(profil)) redirect("/profil?lengkapi=1");
  return children;
}
