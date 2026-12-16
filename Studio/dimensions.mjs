import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { Box3, Vector3 } from "three";
import fs from "node:fs";
const buf = fs.readFileSync(
  (process.env.M1_SOURCE || "../Quantz_M1") + "/Full/Quantz-M1-Rev-F.glb",
);
const { scene } = await new GLTFLoader().parseAsync(
  buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.length),
  "",
);
scene.updateMatrixWorld(true);
for (let part of ["Board", "Base", "Cover", "Fasteners", null]) {
  const box = new Box3().setFromObject(
    part ? scene.getObjectByName(part) : scene,
    true,
  );
  console.log(
    part,
    ...[box.min, box.max, box.getSize(new Vector3())].map((v) =>
      [v.x, v.z, v.y].map((a) => (a * 1000).toFixed(3)),
    ),
  );
}
