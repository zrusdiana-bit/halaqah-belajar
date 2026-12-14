// Koreksi jawaban refleksi dengan Claude lalu simpan nilainya ke rapor.
// Dipanggil oleh murid sesudah mengirim jawaban, atau oleh admin untuk mengoreksi ulang.
import { GalatKelas, koreksi } from "@/lib/kelas/claude";
import { balasGalat, cekDb, klienPengguna, klienServer } from "@/lib/kelas/server";

export const runtime = "nodejs";
export const maxDuration = 300;

type Jawaban = { id: string; sesi_id: string; jawaban: string[]; status: string; nilai: number | null; umpan_balik: unknown };

export async function POST(req: Request) {
  let server: ReturnType<typeof klienServer> | undefined;
  let id: string | undefined;
  try {
    const db = klienPengguna(req);
    const isi = (await req.json().catch(() => ({}))) as { id?: string; ulang?: boolean };
    if (!isi.id) throw new GalatKelas("PERMINTAAN_SALAH", "id jawaban wajib.");
    // RLS: murid hanya bisa membaca jawabannya sendiri, admin bisa semua
    const rows = cekDb(await db.from("ko_jawaban").select("id, sesi_id, jawaban, status, nilai, umpan_balik").eq("id", isi.id)) as Jawaban[];
    const j = rows[0];
    if (!j) throw new GalatKelas("TIDAK_DITEMUKAN", "Jawaban tidak ditemukan.");
    if (j.status === "dinilai") {
      const admin = isi.ulang && cekDb(await db.rpc("is_admin"));
      if (!admin) return Response.json({ status: j.status, nilai: j.nilai, umpan_balik: j.umpan_balik });
    }
    server = klienServer();
    id = j.id;
    const sesi = cekDb(await server.from("ko_sesi").select("judul, ringkasan, ko_mapel(nama)").eq("id", j.sesi_id).single()) as unknown as {
      judul: string;
      ringkasan: string;
      ko_mapel: { nama: string } | null;
    };
    const soal = cekDb(await server.from("ko_refleksi").select("no, pertanyaan, panduan").eq("sesi_id", j.sesi_id).order("no")) as {
      no: number;
      pertanyaan: string;
      panduan: string;
    }[];
    const hasil = await koreksi({ mapel: sesi.ko_mapel?.nama ?? "", judul: sesi.judul, ringkasan: sesi.ringkasan }, soal, j.jawaban);
    const umpan_balik = { per_soal: hasil.per_soal, ringkasan: hasil.ringkasan };
    cekDb(
      await server
        .from("ko_jawaban")
        .update({ status: "dinilai", nilai: hasil.nilai, umpan_balik, dinilai_at: new Date().toISOString() })
        .eq("id", j.id),
    );
    return Response.json({ status: "dinilai", nilai: hasil.nilai, umpan_balik });
  } catch (e) {
    if (server && id) await server.from("ko_jawaban").update({ status: "gagal" }).eq("id", id).neq("status", "dinilai");
    return balasGalat(e);
  }
}
