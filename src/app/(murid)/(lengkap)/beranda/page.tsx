import Link from "next/link";
import { Alert, Card, Judul, TautanTombol } from "@/components/ui";
import { ambilSesi } from "@/lib/sesi";
import { ambilHalaqahSaya } from "@/lib/halaqah-saya";
import { jadwalBerikutnya, jamPendek } from "@/lib/jadwal";
import { NAMA_HARI, bagianWIB } from "@/lib/waktu";

export const metadata = { title: "Beranda — Halaqah Belajar" };

export default async function Beranda() {
  const { profil, supabase } = await ambilSesi();
  const sekarang = new Date();
  const hariIni = bagianWIB(sekarang).isoTanggal;
  const halaqah = await ambilHalaqahSaya(supabase);
  const [{ data: pengumuman }, { data: soalTerbuka }, { data: sudah }] = await Promise.all([
    supabase.from("pengumuman").select("id, isi, halaqah_id").gte("berlaku_sampai", hariIni).order("created_at", { ascending: false }),
    supabase
      .from("soal_set")
      .select("id, judul, ditutup_pada, materi(judul)")
      .lte("dibuka_pada", sekarang.toISOString())
      .gt("ditutup_pada", sekarang.toISOString())
      .returns<{ id: string; judul: string; ditutup_pada: string; materi: { judul: string } }[]>(),
    supabase.from("jawaban").select("soal_set_id").eq("murid_id", profil.id),
  ]);
  const sudahDikerjakan = new Set(sudah?.map((s) => s.soal_set_id));
  const belum = soalTerbuka?.filter((s) => !sudahDikerjakan.has(s.id)) ?? [];

  return (
    <>
      <Judul sub="Semoga Allah memudahkan belajar kita.">
        Assalamu&apos;alaikum, {profil.nama_panggilan || profil.nama_lengkap}
      </Judul>

      {halaqah.length === 0 ? (
        <Card>
          <p className="mb-3">Anda belum bergabung ke halaqah. Masukkan kode halaqah dari Ustadz untuk mulai belajar.</p>
          <TautanTombol href="/gabung">Gabung halaqah</TautanTombol>
        </Card>
      ) : (
        <div className="space-y-4">
          {pengumuman?.map((p) => (
            <Alert key={p.id}>
              📢 <b>{halaqah.find((h) => h.id === p.halaqah_id)?.nama}:</b> {p.isi}
            </Alert>
          ))}

          {belum.length > 0 && (
            <Card className="border-amber-300 bg-amber-50">
              <h2 className="mb-2 font-semibold">Soal yang belum dikerjakan</h2>
              <ul className="space-y-2">
                {belum.map((s) => (
                  <li key={s.id}>
                    <Link href={`/soal/${s.id}`} className="flex items-center justify-between gap-2">
                      <span>
                        {s.judul}
                        <span className="block text-xs text-stone-600">{s.materi.judul}</span>
                      </span>
                      <span className="rounded-lg bg-hijau-700 px-3 py-1 text-sm text-white">Kerjakan</span>
                    </Link>
                  </li>
                ))}
              </ul>
            </Card>
          )}

          <Card>
            <div className="mb-2 flex items-center justify-between">
              <h2 className="font-semibold">Pertemuan berikutnya</h2>
              <Link href="/jadwal" className="text-sm text-hijau-700 underline">
                Semua jadwal
              </Link>
            </div>
            <ul className="divide-y divide-stone-100">
              {halaqah.map((h) => {
                const j = jadwalBerikutnya(h.jadwal, sekarang);
                return (
                  <li key={h.id} className="py-2">
                    <p className="font-medium">{h.nama}</p>
                    <p className="text-sm text-stone-600">
                      {j
                        ? `${NAMA_HARI[j.hari]}, ${jamPendek(j.jam_mulai)} WIB · ${h.masjid.nama}${j.tema ? ` · ${j.tema}` : ""}`
                        : "Jadwal belum diatur"}
                    </p>
                  </li>
                );
              })}
            </ul>
          </Card>
        </div>
      )}
    </>
  );
}
