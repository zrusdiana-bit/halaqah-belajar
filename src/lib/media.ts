export const BATAS_PDF = 10 * 1024 * 1024;

/** Alamat sematan YouTube, atau null jika bukan tautan YouTube. */
export function embedYouTube(url: string): string | null {
  let u: URL;
  try {
    u = new URL(url);
  } catch {
    return null;
  }
  const host = u.hostname.replace(/^(www|m)\./, "");
  let id: string | null = null;
  if (host === "youtu.be") id = u.pathname.slice(1);
  else if (host === "youtube.com") {
    id = u.searchParams.get("v") ?? u.pathname.match(/^\/(?:live|shorts|embed)\/([^/]+)/)?.[1] ?? null;
  }
  return id && /^[\w-]{11}$/.test(id) ? `https://www.youtube-nocookie.com/embed/${id}` : null;
}

export function validasiPDF(berkas: { type: string; size: number }): string | null {
  if (berkas.type !== "application/pdf") return "Berkas harus berformat PDF";
  if (berkas.size > BATAS_PDF) return "Ukuran PDF maksimal 10 MB";
  return null;
}
