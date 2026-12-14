// Bantuan untuk route handler kelas online: klien Supabase atas nama pengguna dan atas nama server.
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { GalatKelas } from "./claude";

const opsi = { auth: { persistSession: false, autoRefreshToken: false } };

// Klien yang bertindak sebagai pengguna pemilik token, sehingga RLS dan fungsi database tetap berlaku.
export function klienPengguna(req: Request): SupabaseClient {
  const auth = req.headers.get("authorization") ?? "";
  if (!/^Bearer\s+\S+$/i.test(auth)) throw new GalatKelas("BELUM_MASUK", "Silakan masuk terlebih dahulu.");
  return createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    ...opsi,
    global: { headers: { Authorization: auth } },
  });
}

// Klien server (service role) untuk membaca panduan koreksi dan menyimpan nilai. Jangan pernah dikirim ke browser.
export function klienServer(): SupabaseClient {
  const kunci = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!kunci) throw new GalatKelas("SERVER_BELUM_DIATUR", "SUPABASE_SERVICE_ROLE_KEY belum diisi di Vercel.");
  return createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, kunci, opsi);
}

const STATUS: Record<string, number> = {
  BELUM_MASUK: 401,
  BUKAN_ADMIN: 403,
  TIDAK_DITEMUKAN: 404,
  PERMINTAAN_SALAH: 400,
  CLAUDE_BELUM_DIATUR: 503,
  SERVER_BELUM_DIATUR: 503,
  CLAUDE_SIBUK: 429,
};

export function balasGalat(e: unknown): Response {
  if (e instanceof GalatKelas) {
    return Response.json({ kode: e.kode, pesan: e.message }, { status: STATUS[e.kode] ?? 502 });
  }
  console.error("kelas api:", e);
  return Response.json({ kode: "GALAT", pesan: "Terjadi kesalahan di server." }, { status: 500 });
}

export function cekDb<T>(hasil: { data: T; error: { message: string } | null }): T {
  if (hasil.error) {
    const m = hasil.error.message;
    if (m.includes("BUKAN_ADMIN")) throw new GalatKelas("BUKAN_ADMIN", "Hanya admin.");
    if (/JWT|token/i.test(m)) throw new GalatKelas("BELUM_MASUK", "Sesi masuk berakhir, silakan masuk lagi.");
    throw new GalatKelas("DB", m);
  }
  return hasil.data;
}
