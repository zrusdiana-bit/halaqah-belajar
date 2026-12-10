import { describe, expect, it } from "vitest";
import { NAMA_HARI, formatWIB } from "@/lib/waktu";

describe("formatWIB", () => {
  it("formats the time in WIB", () => {
    expect(formatWIB("2026-12-10T10:24:00Z", "jam")).toBe("17.24");
  });
  it("crosses midnight into the next WIB date", () => {
    expect(formatWIB("2026-12-10T18:00:00Z", "tanggal")).toBe("11 Desember 2026");
  });
  it("formats date and time together", () => {
    expect(formatWIB(new Date("2026-12-10T10:24:00Z"), "lengkap")).toBe("10 Desember 2026, 17.24");
  });
});

describe("NAMA_HARI", () => {
  it("starts on Ahad and has Jumat at index 5", () => {
    expect(NAMA_HARI[0]).toBe("Ahad");
    expect(NAMA_HARI[5]).toBe("Jumat");
  });
});
