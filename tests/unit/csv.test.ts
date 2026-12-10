import { describe, expect, it } from "vitest";
import { keCSV } from "@/lib/csv";

describe("keCSV", () => {
  const kolom = [
    { kunci: "nama", judul: "Nama" },
    { kunci: "skor", judul: "Skor" },
  ];
  it("starts with a BOM and uses ; as separator", () => {
    expect(keCSV([{ nama: "Ahmad", skor: 90 }], kolom)).toBe("﻿Nama;Skor\r\nAhmad;90");
  });
  it("quotes values containing ; \" or newlines", () => {
    expect(keCSV([{ nama: 'Abu "Bakar"; RA', skor: null }], kolom)).toBe('﻿Nama;Skor\r\n"Abu ""Bakar""; RA";');
  });
  it("neutralises spreadsheet formulas", () => {
    expect(keCSV([{ nama: "=HYPERLINK(1)", skor: 1 }], kolom)).toBe("﻿Nama;Skor\r\n'=HYPERLINK(1);1");
  });
});
