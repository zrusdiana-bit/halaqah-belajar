import { defineConfig, devices } from "@playwright/test";

export default defineConfig({
  testDir: "tests/e2e",
  use: { baseURL: "http://localhost:3100", ...devices["Pixel 5"], channel: process.env.PW_CHANNEL },
  webServer: {
    command: "npm run start -- -p 3100",
    url: "http://localhost:3100/masuk",
    reuseExistingServer: true,
    timeout: 60_000,
  },
});
