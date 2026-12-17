import { build } from "esbuild";
import fs from "node:fs";
import { gzipSync } from "node:zlib";
const read=(p)=>fs.readFileSync(p,"utf8");
const data={glb:gzipSync(fs.readFileSync("C1-detail.glb"),{level:9}).toString("base64"),light:fs.readFileSync("studio.exr").toString("base64")};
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
  "Quantz-C1-Studio.html",
  read("template.html")
    .replace(
      /__(full-six|case-six|bare-six|full-photo|case-photo|bare-photo|ports-photo|rear-photo|storage-photo|silicon-photo|exploded-photo)__/g,
      (_, name) =>
        "data:image/webp;base64," +
        fs.readFileSync("../Hardware/gallery/"+name + ".webp").toString("base64"),
    )
    .replace("__ASSETS__", () => JSON.stringify(data))
    .replace("__BUNDLE__", () => js) +
    "\n<!--\n" +
    read("node_modules/three/LICENSE") +
    "\n-->\n",
);
