import * as T from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { EXRLoader } from "three/addons/loaders/EXRLoader.js";
const $ = (id) => document.getElementById(id),
  stage = $("stage"),
  v = (...a) => new T.Vector3(...a);
const assets = JSON.parse($("data").textContent);
$("data").remove();
const clamp = T.MathUtils.clamp,
  pi = Math.PI;
const canvas = (w, h) =>
  Object.assign(document.createElement("canvas"), { width: w, height: h });
const pressed = (el, on) => el.setAttribute("aria-pressed", String(on));
function decode(encoded) {
  // Avoid a large temporary array of boxed characters on memory-limited phones.
  const binary = atob(encoded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}
async function model(encoded) {
  const stream = new Blob([decode(encoded)])
    .stream()
    .pipeThrough(new DecompressionStream("gzip"));
  return (
    await new GLTFLoader().parseAsync(
      await new Response(stream).arrayBuffer(),
      "",
    )
  ).scene;
}
async function art(src) {
  const tex = await new T.TextureLoader().loadAsync(
    "data:image/webp;base64," + src,
  );
  tex.colorSpace = T.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}
function grain() {
  const c = canvas(512, 512),
    ctx = c.getContext("2d"),
    data = ctx.createImageData(512, 512);
  let seed = 495;
  for (let i = 0; i < data.data.length; i += 4) {
    seed = (1664525 * seed + 1013904223) >>> 0;
    const g = seed >>> 24;
    data.data.set([g, g, g, 255], i);
  }
  ctx.putImageData(data, 0, 0);
  const map = new T.CanvasTexture(c);
  map.wrapS = map.wrapT = T.RepeatWrapping;
  return map;
}
// Compute UVs in the board's local XZ plane. The rear artwork already faces the viewer.
function dress(root, front, back) {
  const grainMap = grain(),
    board = root.getObjectByName("Board");
  let pcb;
  root.traverse((obj) => {
    if (!obj.isMesh) return;
    const g = obj.geometry,
      m = obj.material,
      name = m.name;
    obj.castShadow = obj.receiveShadow = true;
    g.computeBoundingBox();
    const bounds = g.boundingBox.getSize(v());
    if (bounds.x > 0.098 && bounds.x < 0.1) pcb = obj;
    if (name === "Graphite" || (name === "Ink" && bounds.x > 0.104)) {
      const pos = g.attributes.position,
        uv = [];
      for (let i = 0; i < pos.count; i++)
        uv.push(
          (pos.getX(i) + pos.getY(i) * 0.46) * 15,
          (pos.getZ(i) + pos.getY(i) * 0.72) * 15,
        );
      g.setAttribute("uv", new T.Float32BufferAttribute(uv, 2));
      m.roughness = 0.42;
      m.metalness = 0.1;
      m.bumpMap = grainMap;
      m.bumpScale = 0.078;
      m.color.set(name === "Graphite" ? 0x283943 : 0x141c23);
    }
    if (name === "Jade") {
      m.color.set(0x4beabe);
      m.metalness = 0.35;
      m.roughness = 0.27;
    }
    if (name === "Legends" || name === "Jade") {
      obj.castShadow = false;
      obj.receiveShadow = false;
    }
    if (!name.startsWith("mat_")) return;
    let index = Number(name.substring(4));
    m.metalness = 0.04;
    m.roughness = 0.54;
    if ([0, 2, 5, 11, 17, 19, 20, 21, 22, 24, 26, 29].includes(index)) {
      m.metalness = 0.8;
      m.roughness = 0.26;
    }
    if ([6, 7, 9, 15].includes(index)) {
      m.metalness = 0.73;
      m.roughness = 0.3;
    }
    if ([3, 8, 16, 18, 23, 25, 28].includes(index)) m.color.set(0x252729);
  });
  if (!pcb) throw Error("PCB surface missing");
  // Project component footprints into two soft occlusion layers, registered
  // with the board texture. Direct lighting supplies the directional shadows.
  const surface = canvas(2376, 2304),
    ctx = surface.getContext("2d");
  ctx.drawImage(front.image, 0, 0);
  root.updateMatrixWorld(true);
  const mask = canvas(1188, 1152),
    brush = mask.getContext("2d");
  for (const part of pcb.parent.children) {
    if (part === pcb) continue;
    const box = new T.Box3().setFromObject(part),
      size = box.getSize(v());
    if (!isFinite(size.x) || size.x < 0.0001) continue;
    brush.fillRect(
      box.min.x * 12000,
      box.min.z * 12000,
      size.x * 12000,
      size.z * 12000,
    );
  }
  // Footprints of the four upgraded connectors, module and charger.
  for (const [x, y, w, d] of [
    [48, 3.5, 8.8, 6.9],
    [64.5, 3.5, 8.8, 6.9],
    [82, 9, 16, 21.5],
    [10.5, 60, 21, 17.8],
    [24, 7, 3, 3],
  ]) {
    brush.fillRect((x - w / 2) * 12, (y - d / 2) * 12, w * 12, d * 12);
  }
  for (const [blur, alpha] of [
    [9, 0.53],
    [27, 0.38],
  ]) {
    ctx.filter = "blur(" + blur + "px)";
    ctx.globalAlpha = alpha;
    ctx.drawImage(mask, 0, 0, 2376, 2304);
  }
  front.image = surface;
  front.needsUpdate = true;
  const geom = pcb.geometry.toNonIndexed(),
    pos = geom.attributes.position,
    n = geom.attributes.normal,
    uv = [];
  const byMaterial = [[], [], []];
  for (let i = 0; i < pos.count; i++) {
    let s = n.getY(i);
    uv.push(
      s > 0 ? pos.getX(i) / 0.099 : 1 - pos.getX(i) / 0.099,
      1 - pos.getZ(i) / 0.096,
    );
    if (i % 3 === 0)
      byMaterial[s > 0.95 ? 1 : s < -0.95 ? 2 : 0].push(i, i + 1, i + 2);
  }
  geom.setAttribute("uv", new T.Float32BufferAttribute(uv, 2));
  geom.clearGroups();
  geom.setIndex(byMaterial.flat());
  let offset = 0;
  byMaterial.forEach((a, i) => {
    geom.addGroup(offset, a.length, i);
    offset += a.length;
  });
  pcb.geometry = geom;
  pcb.material = [
    new T.MeshStandardMaterial({ color: 0x30312b }),
    ...[front, back].map((map) => boardSurface(map)),
  ];
  // Fine etched part numbers, anchored to the component faces.
  for (const [x, z, height, width, lines] of [
    [63, 39, 1.51, 10, ["STM32H743", "VIT6"]],
    [23, 29, 0.91, 5, ["MK 64G"]],
    [23, 40, 0.91, 5, ["MK 64G"]],
    [13.5, 60, 6.6, 8, ["ESP32-C3", "2.4 GHz"]],
    [24, 7, 0.965, 2, ["BQ74"]],
    [8, 39, 1.76, 3, ["DS3231M"]],
    [47, 55, 2.76, 5.2, ["W25Q01JV"]],
    [80, 27.5, 0.96, 2.8, ["8720A"]],
    [42.75, 44.7, 2.013, 2.8, ["1R5"]],
    [64, 79, 1.755, 3.3, ["230"]],
    [75, 79, 1.755, 3.3, ["230"]],
    [86, 79, 1.755, 3.3, ["3485"]],
  ]) {
    const c = canvas(512, 256),
      ctx = c.getContext("2d");
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.font = "bold 71px monospace";
    ctx.fillStyle = x === 13.5 ? "#333733" : "#a0a3a7";
    lines.forEach((s, i) =>
      ctx.fillText(s, 256, 128 + 92 * (i - (lines.length - 1) / 2)),
    );
    const texture = new T.CanvasTexture(c);
    texture.colorSpace = T.SRGBColorSpace;
    const text = new T.Mesh(
      new T.PlaneGeometry(width * 0.001, width * 0.0005),
      new T.MeshStandardMaterial({
        map: texture,
        transparent: true,
        depthWrite: false,
        polygonOffset: true,
        polygonOffsetFactor: -1,
      }),
    );
    text.rotation.x = -pi / 2;
    text.position.set(x * 0.001, (height + 1.6) * 0.001, z * 0.001);
    board.add(text);
  }
}
function boardSurface(map) {
  const m = new T.MeshStandardMaterial({
    map,
    roughness: 0.48,
    metalness: 0.1,
    bumpMap: map,
    bumpScale: 0.043,
  });
  // Exposed copper lands reflect the light source, while solder mask stays diffuse.
  m.onBeforeCompile = (shader) => {
    shader.fragmentShader = shader.fragmentShader.replace(
      "#include <metalnessmap_fragment>",
      [
        "#include <metalnessmap_fragment>",
        "float exposed = smoothstep(.09,.42,diffuseColor.r-diffuseColor.b);",
        "metalnessFactor = mix(metalnessFactor,.86,exposed);",
        "roughnessFactor = mix(roughnessFactor,.245,exposed);",
      ].join("\n"),
    );
  };
  return m;
}
function contact() {
  const c = canvas(768, 768),
    ctx = c.getContext("2d");
  for (const [blur, opacity, dx, dy, size] of [
    [49, 0.29, 28, -12, 510],
    [18, 0.33, 6, 1, 506],
    [6, 0.29, 2, 0, 505],
  ]) {
    ctx.filter = "blur(" + blur + "px)";
    ctx.fillStyle = "rgba(16,29,38," + opacity + ")";
    ctx.beginPath();
    ctx.roundRect(384 - size / 2 + dx, 384 - size / 2 + dy, size, size, 27);
    ctx.fill();
  }
  const map = new T.CanvasTexture(c);
  map.colorSpace = T.SRGBColorSpace;
  const plane = new T.Mesh(
    new T.PlaneGeometry(1, 1),
    new T.MeshBasicMaterial({
      map,
      transparent: true,
      depthWrite: false,
      toneMapped: false,
    }),
  );
  plane.rotation.x = -pi / 2;
  return plane;
}
const compactGPU = matchMedia("(pointer: coarse)").matches || innerWidth <= 600;
const photos = $("photos");
for (const sheet of photos.querySelectorAll(".sheet")) {
  sheet.onclick = () => {
    sheet.classList.toggle("expanded");
    sheet.scrollLeft = 0;
  };
}
function fallback() {
  $("viewer").hidden = true;
  photos.hidden = false;
  $("back3d").hidden = true;
  $("load").hidden = false;
  $("load").textContent = "18 rendered views · 3D requires WebGL 2";
}
stage.addEventListener("webglcontextlost", fallback);
async function main() {
  if (!window.WebGL2RenderingContext || !window.DecompressionStream)
    return fallback();
  const renderer = new T.WebGLRenderer({
    canvas: stage,
    alpha: true,
    antialias: true,
    powerPreference: "high-performance",
  });
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 0.94;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = T.PCFSoftShadowMap;
  renderer.shadowMap.autoUpdate = false;
  const scene = new T.Scene();
  const ortho = new T.OrthographicCamera(-100, 100, 100, -100, 0.1, 1400);
  const lens = new T.PerspectiveCamera(35, 1, 1, 1400);
  let cam = ortho;
  // The offline studio uses the same CC0 softbox environment as the Cycles camera.
  const hdr = new EXRLoader()
    .setDataType(T.HalfFloatType)
    .parse(decode(assets.light).buffer);
  const env = new T.DataTexture(
      hdr.data,
      hdr.width,
      hdr.height,
      T.RGBAFormat,
      T.HalfFloatType,
    ),
    pmrem = new T.PMREMGenerator(renderer);
  env.mapping = T.EquirectangularReflectionMapping;
  env.colorSpace = T.LinearSRGBColorSpace;
  env.minFilter = env.magFilter = T.LinearFilter;
  env.needsUpdate = true;
  scene.environment = pmrem.fromEquirectangular(env).texture;
  scene.environmentIntensity = 0.52;
  env.dispose();
  pmrem.dispose();
  const key = new T.DirectionalLight(0xfff6e8, 2.05);
  key.position.set(-150, 275, 95);
  key.castShadow = true;
  Object.assign(key.shadow.camera, {
    left: -110,
    right: 110,
    top: 114,
    bottom: -114,
    near: 2,
    far: 580,
  });
  const mapSize = compactGPU ? 1536 : 2048;
  key.shadow.mapSize.set(mapSize, mapSize);
  key.shadow.normalBias = 0.048;
  key.shadow.bias = -0.00008;
  const rim = new T.DirectionalLight(0xd3e6ff, 0.91);
  rim.position.set(1, 1, -2);
  const bounce = new T.DirectionalLight(0xeaf3ff, 0);
  bounce.position.set(-0.4, -1, 0.85);
  scene.add(bounce, key, rim, new T.HemisphereLight(0xffffff, 0xe0edff, 0.38));
  $("load").textContent = "Preparing the board and enclosure…";
  const [root, detail, front, back] = await Promise.all([
    model(assets.glb),
    model(assets.detail),
    art(assets.front),
    art(assets.back),
  ]);
  for (const k in assets) delete assets[k];
  $("load").textContent = "Lighting the model…";
  const pcbGroup = root.getObjectByName("Board");
  const caps = root.getObjectByName("Fasteners");
  const inserts = new T.Group();
  root.add(inserts);
  caps.clear();
  // Remove the coarse CAD proxy only in the visual scene. Do not alter the PCB.
  for (const name of ["A1", "J1", "J2", "J3"])
    root.getObjectByName(name).removeFromParent();
  dress(root, front, back);
  for (const o of [...detail.children]) {
    o.traverse((p) => {
      if (p.isMesh) p.castShadow = p.receiveShadow = true;
    });
    if (o.name.startsWith("Caps_")) caps.add(o);
    else if (o.name.startsWith("Inserts_")) inserts.add(o);
    else {
      o.position.y += 0.0016;
      pcbGroup.add(o);
    }
  }

  root.scale.setScalar(1000);
  root.position.set(-49.5, 0, -48);
  const cover = root.getObjectByName("Cover"),
    tray = root.getObjectByName("Base"),
    board = root.getObjectByName("Board"),
    bolts = root.getObjectByName("Fasteners");
  const shadow = contact();
  scene.add(root, shadow);
  // Reduce reflected room light on the enclosed board as the shell closes.
  const boardMaterials = new Map();
  board.traverse((o) => {
    if (!o.isMesh) return;
    for (const m of [o.material].flat()) {
      boardMaterials.set(m, m.color.clone());
      m.envMap = scene.environment;
    }
  });
  const modes = ["Full assembly", "Case only", "Bare board"],
    angles = [
      [-0.543, 0.65],
      [0, pi / 2],
      [0, 0],
      [pi / 2, 0],
      [pi, 0],
      [-pi / 2, 0],
      [pi, -pi / 2],
    ];
  const views = [...$("views").children],
    models = [...$("models").children];
  let mode = 0,
    view = 0,
    yaw = angles[0][0],
    pitch = angles[0][1],
    zoom = 1,
    panX = 0,
    panY = 0,
    spread = 0,
    measure = false,
    spin = false;
  let W,
    H,
    last = 0,
    frame = 0,
    cy,
    half,
    space,
    modelBox;
  function resize() {
    W = innerWidth;
    H = innerHeight;
    renderer.setPixelRatio(
      Math.min(
        Math.max(devicePixelRatio, compactGPU ? 1 : 1.25),
        compactGPU ? 1.85 : 2.25,
        (compactGPU ? 1850 : 2900) / Math.max(W, H),
      ),
    );
    renderer.setSize(W, H, false);
    invalidate();
  }
  function layout() {
    const bare = mode === 2,
      full = mode === 0;
    spread = bare ? 0 : +$("spread").value / 100;
    $("percent").textContent = Math.round(spread * 100) + "%";
    $("slider").hidden = bare;
    cover.visible = tray.visible = !bare;
    board.visible = mode !== 1;
    bolts.visible = inserts.visible = full;
    const light = full ? 0.37 + 0.63 * Math.min(1, spread * 1.7) : 1;
    for (const [material, base] of boardMaterials) {
      material.color.copy(base).multiplyScalar(light);
      material.envMapIntensity = light * 0.64;
    }
    cover.position.y = spread * (full ? 0.102 : 0.058);
    bolts.position.y = cover.position.y;
    board.position.y = -0.0016 + spread * 0.042;
    const lower = bare ? -3.505 : -8.7,
      upper = bare ? 13.515 : 18.8 + cover.position.y * 1000;
    cy = (lower + upper) / 2;
    root.position.y = -cy;
    shadow.position.y = lower - cy - 0.15;
    shadow.scale.set(bare ? 148 : 160, bare ? 143.5 : 155, 1);
    shadow.material.opacity = bare ? 0.55 : 0.96;
    half = v(bare ? 50 : 53, (upper - lower) / 2, bare ? 49 : 51.5);
    modelBox = bare ? [99.97, 97.75, 17.02] : [106, 103, 27.5];
    $("name").textContent = modes[mode];
    $("size").textContent = modelBox.join(" × ") + " mm";
    $("sub").textContent = bare
      ? "PCB only · 99 × 96 × 1.6 mm"
      : spread
        ? "Dimensions when closed"
        : "";
    models.forEach((e, i) => pressed(e, i === mode));
    renderer.shadowMap.needsUpdate = true;
    invalidate();
  }
  function select(i) {
    mode = i;
    $("spread").value = 0;
    panX = panY = 0;
    zoom = 1;
    layout();
  }
  function stop() {
    spin = false;
    pressed($("spin"), false);
  }
  function face(i) {
    stop();
    view = i;
    [yaw, pitch] = angles[i];
    panX = panY = 0;
    zoom = 1;
    invalidate();
  }
  function draw() {
    const compact = W <= 800 || H <= 540,
      land = H <= 540 && W > H;
    const top = land ? 59 : compact ? 192 : 78,
      btm = land ? 56 : compact ? 148 : 96;
    const width = W - (measure ? 96 : compact ? 30 : 176),
      height = H - top - btm - (measure ? 65 : 12);
    const x = Math.abs(Math.cos(yaw)),
      z = Math.abs(Math.sin(yaw)),
      p = Math.abs(Math.sin(pitch));
    const w = 2 * (x * half.x + z * half.z),
      h = 2 * ((z * half.x + x * half.z) * p + half.y * Math.cos(pitch));
    const base = Math.max(131, Math.min(151, w * 1.04)),
      tall = Math.max(100, Math.min(134, h * 1.04));
    const fit = Math.min(
      Math.max(100, width) / (spread ? w * 1.07 : Math.max(base, w * 1.06)),
      Math.max(80, height) / (spread ? h * 1.08 : Math.max(tall, h * 1.08)),
    );
    space = fit * zoom * (!measure && view <= 0 ? 0.935 : 1);
    const offsetX = (panX + (land ? W * 0.06 : 0)) / space,
      offsetY = ((top - btm) / 2 + panY) / space;
    // A finite product lens for orbit. Dimension lines and fixed elevations stay orthographic.
    cam = !measure && view <= 0 ? lens : ortho;
    const distance = 296 + spread * 118;
    if (cam === lens) {
      lens.aspect = W / H;
      lens.fov = (2 * Math.atan(H / (2 * space * distance)) * 180) / pi;
      lens.setViewOffset(W, H, -offsetX * space, -offsetY * space, W, H);
    }
    cam.left = -W / 2 / space - offsetX;
    cam.right = W / 2 / space - offsetX;
    cam.top = H / 2 / space + offsetY;
    cam.bottom = -H / 2 / space + offsetY;
    const cp = Math.cos(pitch);
    cam.position
      .set(Math.sin(yaw) * cp, Math.sin(pitch), Math.cos(yaw) * cp)
      .multiplyScalar(cam === lens ? distance : 550);
    cam.up.set(
      -Math.sin(yaw) * Math.sin(pitch),
      cp,
      -Math.cos(yaw) * Math.sin(pitch),
    );
    cam.lookAt(0, 0, 0);
    cam.updateProjectionMatrix();
    shadow.visible = pitch > 0.03;
    bounce.intensity = 0.66 + 1.12 * Math.max(0, -Math.sin(pitch));
    renderer.render(scene, cam);
    views.forEach((e, i) => pressed(e, i === view));
    if (measure) dimensionLines(cam, W, H, modelBox, cy);
    else $("dims").replaceChildren();
  }
  function invalidate() {
    if (!frame) frame = requestAnimationFrame(tick);
  }
  function tick(t) {
    frame = 0;
    if (spin && !stage.getContext("webgl2").isContextLost()) {
      yaw += Math.min(80, t - last) * 0.00038;
      view = -1;
      invalidate();
    }
    last = t;
    draw();
  }
  models.forEach((e, i) => (e.onclick = () => select(i)));
  views.forEach((e, i) => (e.onclick = () => face(i)));
  function reset() {
    face(0);
    $("spread").value = 0;
    layout();
  }
  function setZoom(ratio) {
    zoom = clamp(zoom * ratio, 0.45, 7);
    invalidate();
  }
  $("plus").onclick = () => setZoom(1.25);
  $("minus").onclick = () => setZoom(0.8);
  $("reset").onclick = reset;
  $("spread").oninput = () => {
    if (measure) {
      measure = false;
      pressed($("measure"), false);
    }
    if (+$("spread").value > 0 && Math.abs(pitch) > 0.55) {
      pitch = 0.36;
      view = -1;
    }
    layout();
  };
  $("measure").onclick = () => {
    measure = !measure;
    pressed($("measure"), measure);
    if (measure) {
      $("spread").value = 0;
      zoom = 1;
      panX = panY = 0;
    }
    layout();
  };
  $("theme").onclick = () => {
    pressed($("theme"), document.body.classList.toggle("dark"));
    invalidate();
  };
  $("spin").onclick = () => {
    spin = !spin;
    pressed($("spin"), spin);
    if (spin && Math.abs(pitch) > 1.46) pitch = Math.sign(pitch) * 0.65;
    invalidate();
  };
  $("snap").onclick = async () => {
    stop();
    draw();
    const c = canvas(stage.width, stage.height),
      ctx = c.getContext("2d");
    ctx.fillStyle = document.body.classList.contains("dark")
      ? "#25303a"
      : "#edf1f2";
    ctx.fillRect(0, 0, c.width, c.height);
    ctx.drawImage(stage, 0, 0);
    if (measure) {
      const img = new Image();
      img.src =
        "data:image/svg+xml;charset=utf-8," +
        encodeURIComponent(
          '<svg xmlns="http://www.w3.org/2000/svg" width="' +
            W +
            '" height="' +
            H +
            '">' +
            $("dims").innerHTML +
            "</svg>",
        );
      await img.decode();
      ctx.drawImage(img, 0, 0, c.width, c.height);
    }
    const a = document.createElement("a");
    a.download = "Quantz-M1-" + models[mode].innerText + ".png";
    a.href = c.toDataURL();
    a.click();
  };
  const pointers = new Map();
  function distance() {
    const [a, b] = [...pointers.values()];
    return Math.hypot(a.x - b.x, a.y - b.y);
  }
  function orbit(dx, dy) {
    stop();
    view = -1;
    yaw -= dx * 0.008;
    pitch = clamp(pitch + dy * 0.008, -pi / 2, pi / 2);
    invalidate();
  }
  stage.onpointerdown = (e) => {
    stop();
    stage.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
  };
  stage.onpointermove = (e) => {
    const a = pointers.get(e.pointerId);
    if (!a) return;
    const dx = e.clientX - a.x,
      dy = e.clientY - a.y,
      d = pointers.size === 2 ? distance() : 0;
    a.x = e.clientX;
    a.y = e.clientY;
    if (d) {
      setZoom(distance() / d);
      panX += dx / 2;
      panY += dy / 2;
    } else if (e.shiftKey || e.buttons === 2) {
      panX += dx;
      panY += dy;
      invalidate();
    } else orbit(dx, dy);
  };
  stage.onlostpointercapture =
    stage.onpointercancel =
    stage.onpointerup =
      (e) => pointers.delete(e.pointerId);
  stage.oncontextmenu = (e) => e.preventDefault();
  stage.addEventListener(
    "wheel",
    (e) => {
      e.preventDefault();
      setZoom(Math.exp(-clamp(e.deltaY, -180, 180) * 0.0015));
    },
    { passive: false },
  );
  stage.ondblclick = reset;
  window.onkeydown = (e) => {
    if (!photos.hidden) {
      if (e.key === "Escape" && !$("back3d").hidden) $("back3d").click();
      return;
    }
    if (e.target.tagName === "INPUT") return;
    const i = ["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown"].indexOf(
      e.key,
    );
    if (i !== -1) {
      e.preventDefault();
      orbit([-24, 24, 0, 0][i], [0, 0, 24, -24][i]);
    }
    if (e.key === "Escape") reset();
  };
  $("studioPhoto").onclick = () => {
    stop();
    $("viewer").hidden = true;
    photos.hidden = false;
    const anchor = $(["full", "case", "bare"][mode]);
    anchor.scrollIntoView({ block: "start" });
    $("back3d").focus({ preventScroll: true });
  };
  $("gallery").onclick = () => {
    stop();
    $("viewer").hidden = true;
    photos.hidden = false;
    photos.scrollTop = 0;
    $("back3d").focus({ preventScroll: true });
  };
  $("back3d").onclick = () => {
    photos.hidden = true;
    $("viewer").hidden = false;
    resize();
    $("gallery").focus({ preventScroll: true });
  };
  window.onresize = resize;
  resize();
  layout();
  draw();
  if (renderer.getContext().isContextLost()) return fallback();
  $("load").hidden = true;
  $("back3d").hidden = false;
  photos.hidden = true;
  $("viewer").hidden = false;
}
// Pick the outside projected edge for each measured axis. The populated
// board extends beyond the laminate at the radio and Ethernet connectors.
function dimensionLines(cam, W, H, size, cy) {
  const project = (p) => {
    const a = p.project(cam);
    return [(W * (1 + a.x)) / 2, (H * (1 - a.y)) / 2];
  };
  const [w, d, h] = size,
    center = h < 20 ? v(-0.485, 5.005 - cy, -0.875) : v(0, 5.05 - cy, 0),
    [cx, cy2] = project(center.clone());
  const lengths = [w, h, d],
    offset = innerWidth < 800 ? 21 : 30;
  const parts = [];
  for (let i = 0; i < 3; i++) {
    let best,
      score = -Infinity;
    for (const j of [-1, 1])
      for (const k of [-1, 1]) {
        const p = center.clone(),
          a = (i + 1) % 3,
          b = (i + 2) % 3;
        p.setComponent(a, p.getComponent(a) + (j * lengths[a]) / 2);
        p.setComponent(b, p.getComponent(b) + (k * lengths[b]) / 2);
        function edge(s) {
          const t = p.clone();
          return project(
            t.setComponent(i, t.getComponent(i) + (s * lengths[i]) / 2),
          );
        }
        const [x, y] = edge(-1),
          [u, z] = edge(1),
          len = Math.hypot(u - x, z - y);
        if (len < 29) continue;
        let nx = (z - y) / len,
          ny = (x - u) / len;
        const side = (x - cx) * nx + (y - cy2) * ny;
        if (side < 0) {
          nx *= -1;
          ny *= -1;
        }
        const value = Math.abs(side) + 0.5 * (ny + nx * 0.44);
        if (value > score) {
          score = value;
          best = { x, y, u, z, nx, ny };
        }
      }
    if (!best) continue;
    const { x, y, u, z, nx, ny } = best;
    const pt = (x, y, a) => [x + nx * a, y + ny * a].join(" ");
    const label = lengths[i] + " mm",
      dx = (x + u) / 2 + nx * offset,
      dy = (y + z) / 2 + ny * offset;
    let deg = (Math.atan2(z - y, u - x) * 180) / pi;
    if (deg > 90) deg -= 180;
    if (deg < -90) deg += 180;
    parts.push(
      '<path fill="none" stroke="#15967e" stroke-width="1.15" d="M' +
        pt(x, y, 4) +
        " L" +
        pt(x, y, offset + 5) +
        " M" +
        pt(u, z, 4) +
        " L" +
        pt(u, z, offset + 5) +
        " M" +
        pt(x, y, offset) +
        " L" +
        pt(u, z, offset) +
        '"/>',
    );
    parts.push(
      '<g transform="translate(' +
        dx +
        "," +
        dy +
        ") rotate(" +
        deg +
        ')"><rect x="-35" y="-11" width="70" height="22" rx="6" fill="#114a43"/><text text-anchor="middle" fill="white" font-family="Arial,sans-serif" font-size="12" y="4">' +
        label +
        "</text></g>",
    );
  }
  $("dims").innerHTML = parts.join("");
}
main().catch((error) => {
  console.warn(error);
  fallback();
});
