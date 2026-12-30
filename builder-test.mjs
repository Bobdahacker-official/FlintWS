import { chromium } from "playwright";
import assert from "node:assert/strict";
import fs from "node:fs";
import { gunzipSync } from "node:zlib";
const b = await chromium.launch({
  executablePath: "/usr/bin/chromium",
  args: ["--no-sandbox"],
});
try {
  const p = await b.newPage();
  p.setDefaultTimeout(15000);
  p.on("pageerror", (e) => console.log(e.message));
  await p.goto(process.argv[2] || "http://localhost:4173");
  assert.equal(await p.locator(".hero small").count(), 0);
  const click = (label) => p.getByText(label, { exact: true }).first().click();
  await click("Start building");
  await click("Custom");
  await p.locator("[data-key=wm]").selectOption("IceWM");
  await click("Advanced");
  await p.locator("[data-key=username]").fill("quantuser");
  await p.locator("[data-key=version]").fill("7.2");
  await click("Custom package list");
  await p.locator("#bulk").fill("cmake, make");
  await click("Add packages");
  await p.locator("#query").fill("kdenlive");
  await p.locator('[data-act="pkg:kdenlive"]').click();
  await p
    .locator("#media")
    .setInputFiles({
      name: "demo.txt",
      mimeType: "text/plain",
      buffer: Buffer.from("FILE_PAYLOAD"),
    });
  await p
    .locator("#wallpaper")
    .setInputFiles({
      name: "wall.png",
      mimeType: "image/png",
      buffer: await p.locator("canvas").first().screenshot(),
    });
  await p.getByText(/wallpaper.png ·/).waitFor();
  await click("Run x86-64 ISO ↗");
  await p.getByLabel("Close").click();
  const done = p.waitForEvent("download", { timeout: 60000 });
  await click("Build ISO");
  const d = await done,
    iso = fs.readFileSync(await d.path());
  const tar = gunzipSync(
    iso.subarray(
      33200 * 2048,
      33200 * 2048 + iso.readUInt32LE(40960 + 686 + 10),
    ),
  );
  for (const text of ["quantuser", "icewm-session", "cmake", "kdenlive", "7.2"])
    assert(tar.includes(text), text);
  assert(iso.includes("FILE_PAYLOAD"));
  assert(iso.subarray(65 * 1048576).includes("wallpaper.png"));
  await p.getByLabel("Close").click();
  await p.setViewportSize({ width: 375, height: 760 });
  assert.equal(await p.evaluate(() => document.body.scrollWidth), 375);
  console.log(
    d.suggestedFilename(),
    iso.length,
    "custom session, media, catalog and mobile checks passed",
  );
} finally {
  await b.close();
}
