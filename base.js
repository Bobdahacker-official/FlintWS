import fs from "node:fs";
import { hash } from "./image.js";
const data = process.env.LOCAL_ISO
  ? fs.readFileSync(process.env.LOCAL_ISO)
  : new Uint8Array(
      await (
        await fetch(
          "https://dl-cdn.alpinelinux.org/alpine/v3.22/releases/x86_64/alpine-virt-3.22.8-x86_64.iso",
        )
      ).arrayBuffer(),
    );
if (
  (await hash(data)) !==
  "93ccf2243ee4fc19c78063774f92ff3d328390bae76bda5bfeaf42db46ce5059"
)
  throw Error("Bad ISO");
fs.writeFileSync("dist/base.iso", data);
const preview = process.env.LOCAL_X86
  ? fs.readFileSync(process.env.LOCAL_X86)
  : new Uint8Array(
      await (
        await fetch(
          "https://dl-cdn.alpinelinux.org/alpine/v3.22/releases/x86/alpine-virt-3.22.8-x86.iso",
        )
      ).arrayBuffer(),
    );
if (
  (await hash(preview)) !==
  "6f47c45a324f636c0d35ddbe1c8f494b93f146e08cf574c5eb78e492df0d3f17"
)
  throw Error("Bad x86 ISO");
fs.writeFileSync("dist/x86.iso", preview);
for (const name of ["v86.wasm", "v86-fallback.wasm", "libv86.js"])
  fs.copyFileSync("node_modules/v86/build/" + name, "dist/" + name);
fs.copyFileSync("node_modules/v86/LICENSE", "dist/v86-license.txt");
