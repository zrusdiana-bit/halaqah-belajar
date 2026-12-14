// Admin: buat draf soal refleksi untuk satu sesi dengan Claude. Draf dikembalikan ke halaman admin
// untuk diperiksa dan disunting sebelum disimpan lewat ko_admin_refleksi_simpan.
import { buatSoal, GalatKelas } from "@/lib/kelas/claude";
import { balasGalat, cekDb, klienPengguna } from "@/lib/kelas/server";

export const runtime = "nodejs";
export const maxDuration = 300;

type SesiKurikulum = { id: string; judul: string; pdf: string; ringkasan: string };
type MapelKurikulum = { nama: string; sesi: SesiKurikulum[] };

export async function POST(req: Request) {
  try {
    const db = klienPengguna(req);
    const isi = (await req.json().catch(() => ({}))) as { sesi?: string; jumlah?: number };
    const jumlah = Math.max(1, Math.min(10, Math.round(Number(isi.jumlah) || 3)));
    // ko_admin_kurikulum sekaligus memastikan pemanggil adalah admin
    const kurikulum = cekDb(await db.rpc("ko_admin_kurikulum")) as MapelKurikulum[];
    let mapel = "";
    let sesi: SesiKurikulum | undefined;
    for (const m of kurikulum) {
      sesi = m.sesi.find((s) => s.id === isi.sesi);
      if (sesi) { mapel = m.nama; break; }
    }
    if (!sesi) throw new GalatKelas("TIDAK_DITEMUKAN", "Sesi tidak ditemukan.");
    let pdf: Buffer | undefined;
    if (sesi.pdf) {
      const { data, error } = await db.storage.from("kelas").download(sesi.pdf);
      if (error || !data) throw new GalatKelas("PDF_GAGAL", "PDF sesi tidak bisa dibaca dari penyimpanan.");
      pdf = Buffer.from(await data.arrayBuffer());
    }
    if (!pdf && !sesi.ringkasan.trim()) {
      throw new GalatKelas("PERMINTAAN_SALAH", "Unggah PDF atau tulis ringkasan materi dulu. Claude tidak bisa menonton video YouTube.");
    }
    const soal = await buatSoal({ mapel, judul: sesi.judul, ringkasan: sesi.ringkasan }, jumlah, pdf);
    return Response.json({ soal });
  } catch (e) {
    return balasGalat(e);
  }
}
