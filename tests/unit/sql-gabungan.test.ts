import { describe, expect, it } from "vitest";
import { readFileSync, readdirSync } from "node:fs";

describe("supabase/pasang-sekaligus.sql", () => {
  it("contains every migration (run scripts/gabung-sql.sh after changing migrations)", () => {
    const gabungan = readFileSync("supabase/pasang-sekaligus.sql", "utf8");
    for (const f of readdirSync("supabase/migrations")) {
      expect(gabungan).toContain(readFileSync(`supabase/migrations/${f}`, "utf8"));
    }
  });
});
