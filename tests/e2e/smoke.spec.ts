import { expect, test } from "@playwright/test";

test("halaman murid mengarahkan pengunjung ke halaman masuk", async ({ page }) => {
  await page.goto("/beranda");
  await expect(page).toHaveURL(/\/masuk\?lanjut=%2Fberanda/);
  await expect(page.getByRole("heading", { name: "Masuk" })).toBeVisible();
});

test("halaman admin juga terkunci", async ({ page }) => {
  await page.goto("/admin");
  await expect(page).toHaveURL(/\/masuk/);
});

test("daftar menolak kata sandi pendek", async ({ page }) => {
  await page.goto("/daftar");
  await page.getByLabel("Nama lengkap").fill("Ahmad");
  await page.getByLabel("Email").fill("ahmad@contoh.id");
  await page.locator("input[name=sandi]").fill("abc");
  await page.getByLabel("Ulangi kata sandi").fill("abc");
  // lewati validasi bawaan browser agar pesan dari server terlihat
  await page.locator("form").evaluate((f: HTMLFormElement) => (f.noValidate = true));
  await page.getByRole("button", { name: "Daftar" }).click();
  await expect(page.locator("form [role=alert]")).toHaveText("Kata sandi minimal 8 karakter");
});
