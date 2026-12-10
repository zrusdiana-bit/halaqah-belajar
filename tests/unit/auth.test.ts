import { describe, expect, it } from "vitest";
import { terjemahkanGalat, validasiDaftar } from "@/lib/auth";

describe("validasiDaftar", () => {
  const sah = { nama: "Ahmad Fauzi", email: "ahmad@contoh.id", sandi: "rahasia123", ulangi: "rahasia123" };
  it("accepts valid input", () => expect(validasiDaftar(sah)).toBeNull());
  it("rejects short password", () =>
    expect(validasiDaftar({ ...sah, sandi: "abc", ulangi: "abc" })).toBe("Kata sandi minimal 8 karakter"));
  it("rejects mismatched passwords", () =>
    expect(validasiDaftar({ ...sah, ulangi: "lain12345" })).toBe("Ulangi kata sandi tidak sama"));
  it("rejects empty name", () => expect(validasiDaftar({ ...sah, nama: "  " })).toBe("Nama lengkap wajib diisi"));
  it("rejects invalid email", () => expect(validasiDaftar({ ...sah, email: "ahmad" })).toBe("Alamat email tidak valid"));
});

describe("terjemahkanGalat", () => {
  it("translates wrong credentials", () =>
    expect(terjemahkanGalat("Invalid login credentials")).toBe("Email atau kata sandi salah"));
  it("translates existing account", () =>
    expect(terjemahkanGalat("User already registered")).toBe("Email ini sudah terdaftar. Silakan masuk."));
  it("falls back to a generic message", () =>
    expect(terjemahkanGalat("something odd")).toBe("Terjadi kesalahan. Silakan coba lagi."));
});
