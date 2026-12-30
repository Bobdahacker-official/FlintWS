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
