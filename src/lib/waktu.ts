export const ZONA = "Asia/Jakarta";

export const NAMA_HARI = ["Ahad", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"] as const;

type Pola = "tanggal" | "jam" | "lengkap";

const fmtTanggal = new Intl.DateTimeFormat("id-ID", {
  timeZone: ZONA,
  day: "numeric",
  month: "long",
  year: "numeric",
});
const fmtJam = new Intl.DateTimeFormat("id-ID", {
  timeZone: ZONA,
  hour: "2-digit",
  minute: "2-digit",
  hour12: false,
});

export function formatWIB(d: Date | string, pola: Pola): string {
  const t = typeof d === "string" ? new Date(d) : d;
  const tanggal = fmtTanggal.format(t);
  const jam = fmtJam.format(t).replace(":", ".");
  if (pola === "tanggal") return tanggal;
  if (pola === "jam") return jam;
  return `${tanggal}, ${jam}`;
}

/** Bagian tanggal/jam dalam WIB, untuk perhitungan (bukan tampilan). */
export function bagianWIB(d: Date): { hari: number; menit: number; isoTanggal: string } {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: ZONA,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    weekday: "short",
    hour12: false,
  }).formatToParts(d);
  const get = (t: string) => parts.find((p) => p.type === t)!.value;
  const hariMap: Record<string, number> = { Sun: 0, Mon: 1, Tue: 2, Wed: 3, Thu: 4, Fri: 5, Sat: 6 };
  const jam = Number(get("hour")) % 24;
  return {
    hari: hariMap[get("weekday")],
    menit: jam * 60 + Number(get("minute")),
    isoTanggal: `${get("year")}-${get("month")}-${get("day")}`,
  };
}

/** Ubah input datetime-local (dianggap WIB) ke ISO UTC. */
export function wibKeISO(lokal: string): string {
  return new Date(`${lokal}:00+07:00`).toISOString();
}

/** Ubah ISO UTC ke nilai datetime-local dalam WIB. */
export function isoKeWIBLokal(iso: string): string {
  const d = new Date(new Date(iso).getTime() + 7 * 3600_000);
  return d.toISOString().slice(0, 16);
}
