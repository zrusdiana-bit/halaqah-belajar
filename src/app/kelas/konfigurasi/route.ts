// Alamat dan kunci publik Supabase untuk halaman statis kelas online (public/kelas/index.html).
// Keduanya memang publik (NEXT_PUBLIC_*); data tetap dijaga Row Level Security dan fungsi di database.
export const dynamic = "force-dynamic";

export function GET() {
  const isi = {
    url: process.env.NEXT_PUBLIC_SUPABASE_URL ?? "",
    key: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "",
  };
  return new Response(`window.KELAS_SB=${JSON.stringify(isi)};`, {
    headers: { "content-type": "application/javascript; charset=utf-8", "cache-control": "no-store" },
  });
}
