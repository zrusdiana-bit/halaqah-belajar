import { describe, expect, it } from "vitest";
import { buatRekap, rataRata } from "@/lib/rekap";

describe("rataRata", () => {
  it("rounds to one decimal", () => expect(rataRata([80, 75, 90])).toBe(81.7));
  it("is null for no scores", () => expect(rataRata([])).toBeNull());
});

describe("buatRekap", () => {
  const murid = [
    { id: "b", nama_lengkap: "Bilal" },
    { id: "a", nama_lengkap: "Ahmad" },
  ];
  const set = [
    { id: "s1", judul: "Latihan 1" },
    { id: "s2", judul: "Latihan 2" },
  ];
  const jawaban = [
    { murid_id: "a", soal_set_id: "s1", skor: 80 },
    { murid_id: "a", soal_set_id: "s2", skor: 100 },
    { murid_id: "b", soal_set_id: "s2", skor: 50 },
  ];
  it("builds one sorted row per student with blanks for missing scores", () => {
    expect(buatRekap(murid, set, jawaban)).toEqual([
      { id: "a", nama: "Ahmad", skor: { s1: 80, s2: 100 }, rata: 90, dikerjakan: 2 },
      { id: "b", nama: "Bilal", skor: { s2: 50 }, rata: 50, dikerjakan: 1 },
    ]);
  });
});
