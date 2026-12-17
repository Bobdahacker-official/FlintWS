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
// Put triangles exposed through the case first in each existing index buffer.
// A closed unit then needs just one short draw range per board material.
// Keep the whole laminate, I/O bank, hatch area, GPIO and side switches.
function partitionBoard(g) {
  const pos = g.getAttribute("position"), idx = g.getIndex();
  if(!idx) return;
  const visible = new Uint8Array(pos.count);
  for(let i=0;i<pos.count;i++){
    const x=pos.getX(i), y=-pos.getZ(i), h=pos.getY(i);
    visible[i] = y<15 || y>77 || x>101 || h<0 || (x>33 && x<85 && y>23 && y<71 && h>6.55);
  }
  const a=idx.array, sorted=new a.constructor(a.length);
  let head=0,tail=a.length;
  for(let i=0;i<a.length;i+=3){
    const keep=visible[a[i]]||visible[a[i+1]]||visible[a[i+2]];
    const j=keep ? head : (tail-=3);
    if(keep)head+=3;
    sorted[j]=a[i];sorted[j+1]=a[i+1];sorted[j+2]=a[i+2];
  }
  a.set(sorted);
  g.userData.closedCount=head;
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
  $("load").textContent = "26 rendered views · 3D requires WebGL 2";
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
  const gl=renderer.getContext(), dbg=gl.getExtension('WEBGL_debug_renderer_info');
  const software=!!dbg && /swiftshader|llvmpipe|software/i.test(gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL));
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.04;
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
  scene.environmentIntensity = 0.75;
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
  const mapSize = software ? 512 : compactGPU ? 1024 : 2048;
  key.shadow.mapSize.set(mapSize, mapSize);
  key.shadow.normalBias = 0.048;
  key.shadow.bias = -0.00008;
  const rim = new T.DirectionalLight(0xd3e6ff, 0.91);
  rim.position.set(1, 1, -2);
  const bounce = new T.DirectionalLight(0xeaf3ff, 0);
  bounce.position.set(-0.4, -1, 0.85);
  scene.add(bounce, key, rim, new T.HemisphereLight(0xffffff, 0xe0edff, 0.38));
  $("load").textContent = "Preparing the board and enclosure…";
  const root = new T.Group();
  const detail = await model(assets.glb);
  for (const k in assets) delete assets[k];
  const layers = {};
  for (const name of ["Board", "Cover", "Hatch", "Tray", "Cooler", "Caps"]) {
    const group = new T.Group();
    group.name=name; root.add(group); layers[name]=group;
  }
  const grainMap=grain();
  for (const o of [...detail.children]) {
    const group = layers[o.name.split("_")[0]];
    if (!group) throw new Error("Unknown C1 layer " + o.name);
    group.add(o);
    o.traverse(p=>{
      if(!p.isMesh)return;
      if(group===layers.Board)partitionBoard(p.geometry);
      const m=p.material;
      const type=m.name;
      const fine=/Silk|Jade|Etched|Pad print|Radio mask/.test(type);
      p.castShadow=!fine;
      p.receiveShadow=true;
      if(fine){m.side=T.DoubleSide;m.polygonOffset=true;m.polygonOffsetFactor=-1;m.polygonOffsetUnits=-2;}
      if(/Graphite polymer|Polymer lower|Black solder|Module lacquer/.test(type)){
        const g=p.geometry, vertices=g.attributes.position,normal=g.attributes.normal;
        const uv=new Float32Array(vertices.count*2);
        for(let i=0;i<vertices.count;i++){
          const x=vertices.getX(i), y=vertices.getY(i),z=vertices.getZ(i);
          const horizontal=Math.abs(normal.getY(i))>.5;
          uv[i*2]=(Math.abs(normal.getX(i))>.5?z:x)/38;
          uv[i*2+1]=(horizontal?z:y)/38;
        }
        g.setAttribute('uv',new T.BufferAttribute(uv,2));
        m.bumpMap=grainMap;
        m.bumpScale=.045;
      }
    });
  }
  root.scale.setScalar(1000);
  root.position.set(-57,0,48);
  const {Board:board,Cover:cover,Hatch:hatch,Tray:tray,Cooler:cooler,Caps:bolts}=layers;
  const shadow=contact();
  scene.add(root,shadow);
  const focus={
    usb:[0,29,0,8,.04,.115,46,"USB 3 + USB 2","J1 and J2 · 23 mm centres"],
    switches:[0,114,41,6,pi/2,.05,62,"Side controls","Power, reset, MaskROM, recovery"],
    rtc:[2,99,15,4,.2,1.2,27,"RTC backup","BT1 · CR1220 · 3 V"],
    mcu:[2,13,42,6,-.57,1.19,32,"Supervisor","U1 · XIAO RP2040"],
    fan:[0,59,47,32,.28,1.16,55,"Active cooling","Intake and heatsink"],
    data:[0,73,0,2,.03,.08,42,"USB-C data + microSD","J3 and J4 · Front"],
    hdmi:[0,40,96,3.6,pi-.08,.08,70,"PD input + dual HDMI","J5 to J7 · 25 mm HDMI pitch"],
    lan:[0,91,96,7,pi+.13,.01,35,"2.5 Gb Ethernet","J8 · 8P8C with link LEDs"],
    cpu:[2,59,47,7.5,-.35,1.19,58,"RK3588 + LPDDR4X","CM3588 · 8 cores · 8 GB"],
    nvme:[2,55,42,-5,0,-pi/2,94,"M.2 2280 · PCIe 3.0 ×4","J10 · NVMe"],
    wifi:[2,74,74,-5,pi,-1.3,49,"AX210 · Wi-Fi 6E","J11 · Bluetooth via USB"],
    gpio:[2,106,48,23,1.27,.47,65,"40-pin GPIO","J9 · 2.54 mm pitch"],
  };
  let detailView=null;
  function clearFocus(){detailView=null;$("inspect").value="";root.position.x=-57;root.position.z=48}
  $("inspect").onchange=()=>{
    const name=$("inspect").value;
    if(!name){reset();return}
    stop(); measure=false;pressed($("measure"),false);
    detailView=focus[name];mode=detailView[0];
    $("spread").value=0;view=-1;
    yaw=detailView[4];pitch=detailView[5];panX=panY=0;zoom=1;
    layout();
  };
  const modes = ["Full assembly", "Case only", "Bare board"],
    angles = [
      [0.52, 0.64],
      [0, pi / 2],
      [0, 0],
      [pi / 2, 0],
      [pi, 0],
      [-pi / 2, 0],
      [0, -pi / 2],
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
  let idlePixelRatio=1, settle;
  function interaction(){
    if(!compactGPU && !software)return;
    clearTimeout(settle);
    const moving=Math.min(idlePixelRatio,(software?550:900)/Math.max(W,H),1);
    if(renderer.getPixelRatio()!==moving)renderer.setPixelRatio(moving);
    settle=setTimeout(()=>{if(renderer.getPixelRatio()!==idlePixelRatio){renderer.setPixelRatio(idlePixelRatio);invalidate()}},220)
  }
  function resize() {
    W = innerWidth;
    H = innerHeight;
    renderer.setPixelRatio(
      Math.min(
        software ? Math.min(devicePixelRatio,820/Math.max(W,H)) : Math.max(devicePixelRatio, compactGPU ? 1 : 1.25),
        compactGPU ? 1.65 : 2,
        (compactGPU ? 1850 : 2900) / Math.max(W, H),
      ),
    );
    renderer.setSize(W, H, false);
    idlePixelRatio=renderer.getPixelRatio();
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
    board.traverse(p=>{
      if(!p.isMesh)return;
      const g=p.geometry;
      g.setDrawRange(0,full && !spread ? g.userData.closedCount ?? Infinity : Infinity);
    });
    cooler.visible=bolts.visible=full;
    hatch.visible=!bare;
    board.position.y=spread*.045;
    cooler.position.y=spread*.079;
    cover.position.y=spread*(full?.121:.061);
    bolts.position.y=cover.position.y+spread*.012;
    hatch.position.y=-spread*.02;
    const lower=bare?-6.6:-13.45-spread*20;
    const upper=bare?36:Math.max(full?36:32,full?33.36+bolts.position.y*1000:32+cover.position.y*1000);
    cy=(lower+upper)/2;
    root.position.set(-57,-cy,48);
    shadow.position.y=lower-cy-.15;
    shadow.scale.set(bare?161:174,bare?143:149,1);
    shadow.material.opacity=bare?.57:.92;
    half=v(bare?57.42:60,(upper-lower)/2,bare?50.51:51);
    modelBox=bare?[114.82,101.02,42.6]:full?[120,102,49.45]:[120,102,45.45];
    $("name").textContent=modes[mode];
    $("size").textContent=modelBox.join(" × ")+" mm";
    $("sub").textContent=bare?"PCB · 114 × 96 × 1.6 mm":spread?"Dimensions when closed":"Shell · 120 × 102 × 44 mm";
    if(detailView){
      const [,x,y,z,,,width,label,info]=detailView;
      root.position.set(-x,-z,y);
      half=v(width/2,width*.24,width*.23);
      $("size").textContent=label;
      $("sub").textContent=info;
    }
    $("viewer").toggleAttribute("data-close",!!detailView || zoom>1.25 || Math.abs(panX)+Math.abs(panY)>55);
    models.forEach((e, i) => pressed(e, i === mode));
    renderer.shadowMap.needsUpdate = true;
    invalidate();
  }
  function select(i) {
    if(detailView)face(0);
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
    if(detailView){clearFocus();layout();}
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
    const top = land ? 59 : compact ? 229 : 78,
      btm = land ? 56 : compact ? 148 : 96;
    const width = W - (measure ? 96 : compact ? 30 : detailView ? 300 : 176),
      height = H - top - btm - (measure ? 65 : 12);
    const x = Math.abs(Math.cos(yaw)),
      z = Math.abs(Math.sin(yaw)),
      p = Math.abs(Math.sin(pitch));
    const w = 2 * (x * half.x + z * half.z),
      h = 2 * ((z * half.x + x * half.z) * p + half.y * Math.cos(pitch));
    const base = Math.max(131, Math.min(151, w * 1.04)),
      tall = Math.max(100, Math.min(134, h * 1.04));
    const fit = detailView ? Math.min(width/detailView[6],height/(detailView[6]*.82)): Math.min(
      Math.max(100, width) / (spread ? w * 1.07 : Math.max(base, w * 1.06)),
      Math.max(80, height) / (spread ? h * 1.08 : Math.max(tall, h * 1.08)),
    );
    space = fit * zoom * (!measure && view <= 0 ? 0.935 : 1);
    const offsetX = (panX + (land ? W * 0.06 : detailView && !compact ? 53 : 0)) / space,
      offsetY = ((top - btm) / 2 + panY) / space;
    // A finite product lens for orbit. Dimension lines and fixed elevations stay orthographic.
    cam = !measure && view <= 0 ? lens : ortho;
    const distance = detailView ? detailView[6]*1.55: 328 + spread * 170;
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
    shadow.visible = !detailView && pitch > 0.03;
    bounce.intensity = 0.66 + 1.12 * Math.max(0, -Math.sin(pitch));
    const overlay=!!detailView || zoom>1.25 || Math.abs(panX)+Math.abs(panY)>55;
    if($("viewer").hasAttribute("data-close")!==overlay)$("viewer").toggleAttribute("data-close",overlay);
    renderer.render(scene, cam);
    views.forEach((e, i) => pressed(e, i === view));
    if (measure) dimensionLines(cam, W, H, modelBox, cy);
    else $("dims").replaceChildren();
  }
  function invalidate() {
    if (!frame && !document.hidden) frame = requestAnimationFrame(tick);
  }
  function tick(t) {
    frame = 0;
    if (spin && !gl.isContextLost()) {
      interaction();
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
    interaction();
    zoom = clamp(zoom * ratio, 0.45, 7);
    invalidate();
  }
  $("plus").onclick = () => setZoom(1.25);
  $("minus").onclick = () => setZoom(0.8);
  $("reset").onclick = reset;
  $("spread").oninput = () => {
    interaction();
    if(detailView)face(0);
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
    if(detailView)face(0);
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
    renderer.setPixelRatio(idlePixelRatio);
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
    a.download = "Quantz-C1-" + models[mode].innerText + ".png";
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
    interaction();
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
    if(e.target.tagName==="SELECT")return;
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
    const match={usb:"ports",data:"ports",hdmi:"rear",lan:"rear",cpu:"silicon",wifi:"storage",nvme:"storage",fan:"exploded"}[$("inspect").value];
    const anchor = match ? $(match+"-render") : $(["full", "case", "bare"][mode]);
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
  document.addEventListener("visibilitychange",()=>{if(!document.hidden)invalidate()});
  window.onresize = resize;
  resize();
  layout();
  if (renderer.getContext().isContextLost()) return fallback();
  $("load").hidden = true;
  $("back3d").hidden = false;
  photos.hidden = true;
  $("viewer").hidden = false;
}
// Pick the outside projected edge for each measured axis. The populated
// board extends beyond the laminate at the button and USB connectors.
function dimensionLines(cam, W, H, size, cy) {
  const project = (p) => {
    const a = p.project(cam);
    return [(W * (1 + a.x)) / 2, (H * (1 - a.y)) / 2];
  };
  const [w, d, h] = size,
    center = w < 119 ? v(0.41, 14.7 - cy, -0.01) : v(0, h/2-13.45-cy, 0),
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
