export function validasiDaftar(d: { nama: string; email: string; sandi: string; ulangi: string }): string | null {
  if (!d.nama.trim()) return "Nama lengkap wajib diisi";
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(d.email.trim())) return "Alamat email tidak valid";
  if (d.sandi.length < 8) return "Kata sandi minimal 8 karakter";
  if (d.sandi !== d.ulangi) return "Ulangi kata sandi tidak sama";
  return null;
}

const PETA_GALAT: [RegExp, string][] = [
  [/invalid login credentials/i, "Email atau kata sandi salah"],
  [/already registered|already been registered/i, "Email ini sudah terdaftar. Silakan masuk."],
  [/email not confirmed/i, "Email belum dikonfirmasi. Periksa kotak masuk email Anda."],
  [/rate limit|too many/i, "Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi."],
  [/should be different/i, "Kata sandi baru harus berbeda dari yang lama"],
  [/password should be at least/i, "Kata sandi minimal 8 karakter"],
  [/expired|invalid.*(token|otp|link)/i, "Tautan sudah kedaluwarsa. Silakan minta tautan baru."],
];

export function terjemahkanGalat(pesan: string): string {
  return PETA_GALAT.find(([pola]) => pola.test(pesan))?.[1] ?? "Terjadi kesalahan. Silakan coba lagi.";
}

/** Hanya izinkan pengalihan ke halaman di situs ini sendiri. */
export function tujuanAman(lanjut: unknown): string {
  const s = typeof lanjut === "string" ? lanjut : "";
  if (!s.startsWith("/") || s.startsWith("//") || s.includes("\\")) return "/beranda";
  const u = new URL(s, "http://situs.lokal");
  return u.origin === "http://situs.lokal" ? u.pathname + u.search : "/beranda";
}
