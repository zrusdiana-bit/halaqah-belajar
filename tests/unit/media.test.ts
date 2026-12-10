import { describe, expect, it } from "vitest";
import { embedYouTube, validasiPDF } from "@/lib/media";

describe("embedYouTube", () => {
  it("handles youtu.be links", () =>
    expect(embedYouTube("https://youtu.be/dQw4w9WgXcQ?si=abc")).toBe("https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ"));
  it("handles watch links", () =>
    expect(embedYouTube("https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10")).toBe(
      "https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ",
    ));
  it("handles live and shorts links", () => {
    expect(embedYouTube("https://youtube.com/live/dQw4w9WgXcQ")).toBe("https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ");
    expect(embedYouTube("https://m.youtube.com/shorts/dQw4w9WgXcQ")).toBe("https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ");
  });
  it("returns null for Google Drive", () => expect(embedYouTube("https://drive.google.com/file/d/abc/view")).toBeNull());
  it("returns null for garbage", () => expect(embedYouTube("bukan url")).toBeNull());
});

describe("validasiPDF", () => {
  it("accepts a small PDF", () => expect(validasiPDF({ type: "application/pdf", size: 1_000_000 })).toBeNull());
  it("rejects other types", () => expect(validasiPDF({ type: "image/png", size: 10 })).toBe("Berkas harus berformat PDF"));
  it("rejects files above 10 MB", () =>
    expect(validasiPDF({ type: "application/pdf", size: 10 * 1024 * 1024 + 1 })).toBe("Ukuran PDF maksimal 10 MB"));
});
