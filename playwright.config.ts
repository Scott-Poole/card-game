import { availableParallelism } from "node:os";
import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "e2e",
  // Drag tests emulate a slow CPU and each test opens multiple browser contexts.
  // Leave capacity for Chromium rendering; honour constrained CPU affinity too.
  workers: Math.min(2, availableParallelism()),
  forbidOnly: !!process.env.CI,
  // CI keeps failure evidence: a trace per failing test plus an HTML report that
  // check.yml uploads. No retries, so a flaky test fails the run instead of hiding.
  retries: 0,
  reporter: process.env.CI
    ? [["list"], ["html", { open: "never" }]]
    : [["list"]],
  use: { browserName: "chromium", trace: "retain-on-failure" },
  timeout: 15000,
});
