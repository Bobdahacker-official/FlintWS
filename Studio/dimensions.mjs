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
const cad = new Box3().setFromObject(scene, true);
const raw = fs.readFileSync("details.glb");
const detail = (
  await new GLTFLoader().parseAsync(
    raw.buffer.slice(raw.byteOffset, raw.byteOffset + raw.length),
    "",
  )
).scene;
const board = scene.getObjectByName("Board");
const fasteners = scene.getObjectByName("Fasteners");
const originalBoard = new Box3().setFromObject(board, true);
fasteners.clear();
for (const name of ["J1", "J2", "J3", "A1"])
  scene.getObjectByName(name).removeFromParent();
for (const o of [...detail.children]) {
  if (o.name.startsWith("Caps_") || o.name.startsWith("Inserts_"))
    fasteners.add(o);
  else {
    o.position.y += 0.0016;
    board.add(o);
  }
}
scene.updateMatrixWorld(true);
for (const [subject, initial] of [
  [scene, cad],
  [board, originalBoard],
]) {
  const revised = new Box3().setFromObject(subject, true);
  for (const point of ["min", "max"]) {
    if (revised[point].distanceTo(initial[point]) > 0.00001)
      throw Error(
        "Exterior changed by more than 0.01 mm on " +
          subject.name +
          " " +
          point,
      );
  }
}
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
