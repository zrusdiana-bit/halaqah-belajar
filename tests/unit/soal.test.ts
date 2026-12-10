import { describe, expect, it } from "vitest";
import { validasiSoal } from "@/lib/soal";

describe("validasiSoal", () => {
  it("accepts a question with 2–5 options and a valid key, dropping empty options", () => {
    expect(validasiSoal("Berapa?", ["1", " ", "2", ""], 2)).toEqual({ pertanyaan: "Berapa?", pilihan: ["1", "2"], kunci: 1 });
  });
  it("requires question text", () => expect(validasiSoal(" ", ["a", "b"], 0)).toBe("Pertanyaan wajib diisi"));
  it("requires at least 2 options", () => expect(validasiSoal("Q", ["a", ""], 0)).toBe("Isi minimal 2 pilihan jawaban"));
  it("rejects more than 5 options", () =>
    expect(validasiSoal("Q", ["a", "b", "c", "d", "e", "f"], 0)).toBe("Maksimal 5 pilihan jawaban"));
  it("requires the key to point at a filled option", () =>
    expect(validasiSoal("Q", ["a", "", "b"], 1)).toBe("Pilih kunci jawaban pada pilihan yang terisi"));
});
