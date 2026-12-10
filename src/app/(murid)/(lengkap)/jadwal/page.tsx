import { Card, Judul } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { ambilHalaqahSaya } from "@/lib/halaqah-saya";
import { jamPendek } from "@/lib/jadwal";
import { NAMA_HARI } from "@/lib/waktu";

export const metadata = { title: "Jadwal — Halaqah Belajar" };

export default async function HalamanJadwal() {
  const { supabase } = await ambilSesi();
  const halaqah = await ambilHalaqahSaya(supabase);
  return (
    <>
      <Judul sub="Semua waktu dalam WIB">Jadwal mengaji</Judul>
      <div className="space-y-4">
        {halaqah.map((h) => (
          <Card key={h.id}>
            <h2 className="font-semibold">{h.nama}</h2>
            <p className="mb-2 text-sm text-stone-600">{h.masjid.nama}</p>
            <ul className="text-sm">
              {[...h.jadwal]
                .sort((a, b) => a.hari - b.hari || a.jam_mulai.localeCompare(b.jam_mulai))
                .map((j) => (
                  <li key={j.id} className="py-1">
                    <b>{NAMA_HARI[j.hari]}</b> {jamPendek(j.jam_mulai)}–{jamPendek(j.jam_selesai)}
                    {j.tema && <span className="text-stone-600"> · {j.tema}</span>}
                  </li>
                ))}
              {h.jadwal.length === 0 && <li className="text-stone-500">Jadwal belum diatur.</li>}
            </ul>
          </Card>
        ))}
        {halaqah.length === 0 && <p className="text-stone-600">Anda belum bergabung ke halaqah.</p>}
      </div>
    </>
  );
}
