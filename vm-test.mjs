import { chromium } from "playwright";
const b = await chromium.launch({
  executablePath: "/usr/bin/chromium",
  args: ["--no-sandbox"],
});
try {
  const p = await b.newPage();
  p.on("pageerror", (e) => console.log(e.message));
  p.on("console", (m) => {
    if (m.type() === "error" || m.type() === "debug")
      console.log(m.text().slice(0, 180));
  });
  await p.goto(process.argv[2] || "http://localhost:4173");
  await p.getByText("Glacier", { exact: true }).click();
  await p.getByText("Boot in browser", { exact: true }).click();
  for (let i = 0; i < 175; i++) {
    await p.waitForTimeout(2500);
    const t = (await p.locator("#display").innerText()).replace(/\s+/g, " ");
    console.log(await p.locator("#progress").innerText(), t.slice(-140));
    if (t.includes("glacier login:")) {
      await p.locator("#enter").click();
      await p.waitForTimeout(2500);
      console.log(
        (await p.locator("#display").innerText())
          .replace(/\s+/g, " ")
          .slice(-250),
      );
      await p.locator("#pause").click();
      await p.getByText("Resume").click();
      await p.getByLabel("Close").click();
      process.exitCode = 0;
      break;
    }
    if (i === 174) throw Error("Guest failed to reach login");
  }
} finally {
  await b.close();
}
