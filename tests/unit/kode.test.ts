import { describe, expect, it } from "vitest";
import { normalisasiKode } from "@/lib/kode";

describe("normalisasiKode", () => {
  it("uppercases and strips spaces", () => expect(normalisasiKode(" ab3 k7m ")).toBe("AB3K7M"));
  it("strips dashes", () => expect(normalisasiKode("ab3-k7m")).toBe("AB3K7M"));
});
