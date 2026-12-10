import { describe, expect, it } from "vitest";
import { SURAH, validasiRentang } from "@/lib/quran";
import { readFileSync, readdirSync } from "node:fs";

describe("SURAH", () => {
  it("has 114 surahs and 6236 ayat", () => {
    expect(SURAH.length).toBe(114);
    expect(SURAH.reduce((a, s) => a + s.ayat, 0)).toBe(6236);
  });
  it("has the right counts at the edges", () => {
    expect(SURAH[0]).toEqual({ no: 1, nama: "Al-Fatihah", ayat: 7 });
    expect(SURAH[1].ayat).toBe(286);
    expect(SURAH[113]).toEqual({ no: 114, nama: "An-Nas", ayat: 6 });
  });
  it("matches the database seed", () => {
    const f = readdirSync("supabase/migrations").find((n) => n.endsWith("_murajaah.sql"))!;
    const sql = readFileSync(`supabase/migrations/${f}`, "utf8");
    for (const s of SURAH) expect(sql).toContain(`(${s.no}, ${s.ayat})`);
  });
});

describe("validasiRentang", () => {
  it("accepts a valid range", () => expect(validasiRentang(78, 1, 40)).toBeNull());
  it("rejects reversed ranges", () =>
    expect(validasiRentang(1, 3, 2)).toBe("Ayat akhir tidak boleh lebih kecil dari ayat awal"));
  it("rejects ranges past the end of the surah", () => expect(validasiRentang(1, 1, 8)).toBe("Al-Fatihah hanya 7 ayat"));
  it("rejects ayat 0", () => expect(validasiRentang(1, 0, 3)).toBe("Isi nomor ayat dengan benar"));
});

import { ringkasMurajaah } from "@/lib/quran";

describe("ringkasMurajaah", () => {
  it("counts sessions, new ayat (merging overlaps) and completed surahs", () => {
    const r = ringkasMurajaah([
      { surat: 1, ayat_dari: 1, ayat_sampai: 4, jenis: "ziyadah" },
      { surat: 1, ayat_dari: 3, ayat_sampai: 7, jenis: "ziyadah" },
      { surat: 78, ayat_dari: 1, ayat_sampai: 10, jenis: "ziyadah" },
      { surat: 112, ayat_dari: 1, ayat_sampai: 4, jenis: "murajaah" },
    ]);
    expect(r).toEqual({ setoran: 4, ayatBaru: 17, surahSelesai: ["Al-Fatihah"] });
  });
});
