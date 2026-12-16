import { build } from "esbuild";
import fs from "node:fs";
import { gzipSync } from "node:zlib";
import { join } from "node:path";
const src = process.env.M1_SOURCE || "../Quantz_M1";
const read = (p) => fs.readFileSync(p, "utf8");
const data = {};
for (const [key, file] of Object.entries({
  glb: "Full/Quantz-M1-Rev-F.glb",
  front: "top.webp",
  back: "bottom.webp",
})) {
  const raw = fs.readFileSync(key === "glb" ? join(src, file) : file);
  data[key] = (key === "glb" ? gzipSync(raw, { level: 8 }) : raw).toString(
    "base64",
  );
}
data.detail = gzipSync(fs.readFileSync("details.glb"), { level: 9 }).toString(
  "base64",
);
data.light = fs
  .readFileSync(process.env.M1_EXR || "studio.exr")
  .toString("base64");
const result = await build({
  entryPoints: ["studio.js"],
  bundle: true,
  minify: true,
  write: false,
  format: "iife",
  legalComments: "inline",
});
const js = result.outputFiles[0].text.replace(/<\/script/gi, "<\\/script");
fs.writeFileSync(
  "Quantz-M1-Studio.html",
  read("template.html")
    .replace(
      /__(full-six|case-six|bare-six|full-photo|case-photo|bare-photo|ports-photo)__/g,
      (_, name) =>
        "data:image/webp;base64," +
        fs.readFileSync(name + ".webp").toString("base64"),
    )
    .replace("__ASSETS__", () => JSON.stringify(data))
    .replace("__BUNDLE__", () => js) +
    "\n<!--\n" +
    read("node_modules/three/LICENSE") +
    "\n-->\n",
);
