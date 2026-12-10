import { Judul, TautanTombol, Card } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";

export const metadata = { title: "Beranda — Halaqah Belajar" };

export default async function Beranda() {
  const { profil, supabase } = await ambilSesi();
  const { count } = await supabase
    .from("anggota_halaqah")
    .select("*", { count: "exact", head: true })
    .eq("murid_id", profil.id);

  return (
    <>
      <Judul sub="Semoga Allah memudahkan belajar kita.">
        Assalamu&apos;alaikum, {profil.nama_panggilan || profil.nama_lengkap}
      </Judul>
      {!count && (
        <Card>
          <p className="mb-3">Anda belum bergabung ke halaqah. Masukkan kode halaqah dari Ustadz untuk mulai belajar.</p>
          <TautanTombol href="/gabung">Gabung halaqah</TautanTombol>
        </Card>
      )}
    </>
  );
}
