import assert from "node:assert/strict";
import fs from "node:fs";
import { build, overlay } from "./image.js";
import { apps, desktops, valid } from "./model.js";
const recipe = {
  name: "Quantz Test",
  host: "quantz-test",
  note: "",
  apps: [],
  dhcp: false,
  clock: false,
  desktop: "Console",
  zone: "UTC",
  color: "#80ceff",
};
assert(valid(recipe));
for (const bad of [
  { apps: ["unknown"] },
  { host: "bad host" },
  { zone: ".." },
  { desktop: "GNOME" },
])
  assert(!valid({ ...recipe, ...bad }));
for (const desktop of desktops)
  assert(overlay({ ...recipe, desktop, apps }).length < 8192);
await assert.rejects(build(new ArrayBuffer(1), recipe), /checksum/);
if (process.argv[2]) {
  const b = Buffer.from(await build(fs.readFileSync(process.argv[2]), recipe));
  const start = b.indexOf("APPEND modules=loop");
  assert(start > 0);
  const end = b.indexOf(10, start);
  const serial = "APPEND modules=loop,squashfs console=ttyS0";
  assert(end - start >= serial.length);
  b.write(serial.padEnd(end - start), start);
  fs.writeFileSync(process.argv[3], b);
}
console.log("Recipe and overlay checks passed");
