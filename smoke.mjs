import { chromium } from "playwright";
let b = await chromium.launch({
  executablePath: "/usr/bin/chromium",
  args: ["--no-sandbox"],
});
let p = await b.newPage({ viewport: { width: 1360, height: 920 } });
p.on("pageerror", (e) => console.log(e.message));
await p.goto(process.argv[2] || "http://localhost:4173");
await p.waitForTimeout(950);
await p.screenshot({ path: "/tmp/home.png" });
console.log((await p.locator("body").innerText()).slice(0, 130));
await p.getByText("Glacier", { exact: true }).click({ timeout: 3000 });
let d = p.waitForEvent("download", { timeout: 25000 });
await p.getByText("Build ISO").click();
console.log((await d).suggestedFilename());
await b.close();
