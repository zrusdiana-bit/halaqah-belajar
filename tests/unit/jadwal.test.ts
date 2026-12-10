import { describe, expect, it } from "vitest";
import { jadwalBerikutnya, type Jadwal } from "@/lib/jadwal";

const kamis: Jadwal = { id: "k", halaqah_id: "h", hari: 4, jam_mulai: "18:30:00", jam_selesai: "19:30:00", tema: null };
const ahad: Jadwal = { id: "a", halaqah_id: "h", hari: 0, jam_mulai: "08:00:00", jam_selesai: "09:30:00", tema: null };

describe("jadwalBerikutnya", () => {
  it("picks today's later session (Thursday 17:24 WIB)", () => {
    expect(jadwalBerikutnya([ahad, kamis], new Date("2026-12-10T10:24:00Z"))?.id).toBe("k");
  });
  it("keeps a session that is in progress", () => {
    expect(jadwalBerikutnya([ahad, kamis], new Date("2026-12-10T11:45:00Z"))?.id).toBe("k");
  });
  it("moves to Sunday after Thursday's session ends (Thursday 19:31 WIB)", () => {
    expect(jadwalBerikutnya([ahad, kamis], new Date("2026-12-10T12:31:00Z"))?.id).toBe("a");
  });
  it("wraps around the week", () => {
    expect(jadwalBerikutnya([kamis], new Date("2026-12-11T01:00:00Z"))?.id).toBe("k");
  });
  it("returns null when there is no schedule", () => {
    expect(jadwalBerikutnya([], new Date())).toBeNull();
  });
});
