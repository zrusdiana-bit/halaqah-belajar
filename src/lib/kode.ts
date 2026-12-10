export const HURUF_KODE = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";

export function normalisasiKode(s: string): string {
  return s.replace(/[\s-]/g, "").toUpperCase();
}
