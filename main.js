import {
  items,
  extras,
  addFiles,
  clearFiles,
  mediaList,
  size,
} from "./builder.js";
import { attach } from "./media.js";
import { catalog } from "./catalog.js";
import { packs } from "./model.js";
import { environment } from "./environment.js";
import { preview } from "./vm.js";
import "./style.css";
import {
  createIcons,
  ArrowRight,
  ArrowUpRight,
  Plus,
  UserRound,
  Download,
  X,
  BookOpen,
  Layers,
  ChevronRight,
  Check,
  Share2,
  Save,
  Trash2,
  Upload,
  Monitor,
  Terminal,
  Compass,
} from "lucide";
import { landscape, terrain } from "./art";
import { apps, colors, desktops, zones, valid } from "./model";
import { build, hash } from "./image";
const $ = (s) => document.querySelector(s),
  dialog = $("dialog"),
  main = $("main");
const icons = () =>
  createIcons({
    icons: {
      ArrowRight,
      ArrowUpRight,
      Plus,
      UserRound,
      Download,
      X,
      BookOpen,
      Layers,
      ChevronRight,
      Check,
      Share2,
      Save,
      Trash2,
      Upload,
      Monitor,
      Terminal,
      Compass,
    },
  });
const esc = (s) =>
  String(s)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll('"', "&quot;");
const icon = (i) => (i ? '<i data-lucide="' + i + '"></i>' : "");
const btn = (action, label, i = "", style = "btn") =>
  '<button type="button" class="' +
  style +
  '" data-act="' +
  action +
  '">' +
  icon(i) +
  label +
  "</button>";
const presets = [
  [
    "Summit",
    "Xfce",
    "A lightweight desktop for everyday use.",
    "firefox git nano htop",
  ],
  [
    "Afterglow",
    "MATE",
    "A creative suite for audio and graphics.",
    "gimp inkscape audacity vlc",
  ],
  ["Glacier", "Console", "A lean command line for virtual machines.", ""],
  [
    "Ember",
    "LXQt",
    "A development workstation with Rust and Go.",
    "git cargo rust go neovim gcc make tmux",
  ],
].map(([name, desktop, note, list], i) => ({
  name,
  host: name.toLowerCase(),
  desktop,
  note,
  apps: list ? list.split(" ") : [],
  zone: "UTC",
  dhcp: true,
  clock: true,
  color: colors[i],
}));
let r = structuredClone(presets[0]),
  state = {},
  gallery = [],
  page = "",
  timer,
  busy = false;
try {
  let d = JSON.parse(localStorage.draft);
  if (valid(d)) r = d;
} catch {}
function notice(t) {
  clearTimeout(timer);
  $("aside").hidden = false;
  $("aside").textContent = t;
  timer = setTimeout(() => ($("aside").hidden = true), 4500);
}
function modal(title, body) {
  dialog.innerHTML =
    '<div class="row justify-between mb-5"><h3>' +
    title +
    '</h3><button aria-label="Close" data-act="close">' +
    icon("x") +
    "</button></div>" +
    body +
    '<p role="alert" class="text-orange-300 mt-3"></p>';
  icons();
  dialog.showModal();
}
async function api(action, data = {}) {
  let res = await fetch(
    "/api/state" + (action === "gallery" ? "?gallery=1" : ""),
    !action || action === "gallery"
      ? {}
      : {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ action, ...data }),
        },
  );
  if (!res.headers.get("content-type")?.includes("json"))
    throw Error("Account service unavailable");
  let body = await res.json();
  if (!res.ok) throw Error(body.error || "Service unavailable");
  if (action === "gallery") gallery = body;
  else {
    state = body;
    nav();
  }
}
function nav() {
  $("header").innerHTML =
    `<nav><a class="brand" href="#home"><svg viewBox="0 0 36 36" fill="none"><path stroke="currentColor" stroke-width="5" d="M18 3 31 10.5V25L18 33 5 25V10.5Z"/><path stroke="currentColor" stroke-width="5" d="m17 18 16 15"/></svg>Quantz</a><div class="links row gap-6">${["Builder", "Showcase", "Library", "Guide"].map((n) => '<a class="' + (page === n ? "active" : "") + '" href="#' + n + '">' + n + "</a>").join("")}</div>${btn("account", state.user || "Sign in", "user-round", "btn ml-auto")}</nav>`;
  icons();
}
function cards(rows, kind) {
  return (
    '<div class="grid md:grid-cols-3 gap-5">' +
    rows
      .map((item, i) => {
        let a = item.recipe || item;
        return `<div><button class="card" data-act="${kind}:${i}"><canvas data-art="${colors.indexOf(a.color)}"></canvas><div class="p-5"><div class="row justify-between"><h3 class="truncate">${esc(a.name)}</h3>${icon("arrow-up-right")}</div><p>${esc(a.note || a.host)}</p><div class="row mt-4 text-xs text-neutral-400">${icon(a.desktop === "Console" ? "terminal" : "monitor")}${a.desktop} · ${a.apps.length} packages ${item.user ? " · @" + esc(item.user) : ""}</div></div></button>${kind === "saved" ? '<div class="row mt-3 justify-between">' + new Date(item.time).toLocaleString() + btn("remove:" + item.id, "Delete", "trash-2", "") + "</div>" : ""}</div>`;
      })
      .join("") +
    "</div>"
  );
}
const section = (title, body, action = "") =>
  '<section class="py-12"><div class="row justify-between mb-6"><h2>' +
  title +
  "</h2>" +
  action +
  "</div>" +
  body +
  "</section>";
function paint() {
  icons();
  document
    .querySelectorAll("[data-art]")
    .forEach((c) => landscape(c, +c.dataset.art));
  if ($("#terrain")) terrain($("#terrain"));
}
function render() {
  nav();
  if (page === "Builder") editor();
  else if (page === "Showcase")
    main.innerHTML =
      section(
        "Community showcase",
        gallery.length
          ? cards(gallery, "shared")
          : "<p>Publish your recipe to start the collection.</p>",
        gallery.some((i) => i.user === state.user)
          ? btn("unpublish", "Unpublish mine")
          : btn("Builder", "Build", "plus"),
      ) + section("Quantz presets", cards(presets, "preset"));
  else if (page === "Library")
    main.innerHTML = section(
      "Your library",
      state.user
        ? state.recipes.length
          ? cards(state.recipes, "saved")
          : "<p>Save a version from the builder to keep it here. Your latest 30 saves stay private.</p>"
        : '<p class="mb-6">Sign in to save versions across devices.</p>' +
            btn("account", "Sign in", "user-round"),
      btn("Builder", "Open draft"),
    );
  else if (page === "Guide")
    main.innerHTML = section(
      "Build guide",
      `<article class="max-w-3xl space-y-5"><h3>01　Choose a starting point</h3><p>Quantz customizes the Alpine Linux 3.22.8 virtual x86-64 live image. Glacier runs offline. For desktops or extra packages, connect a wired DHCP adapter on eth0 before boot. These packages install into RAM on each boot from Alpine repositories.</p><h3>02　Build in your browser</h3><p>The builder downloads a 65 MiB base ISO, checks SHA-256, then adds your configuration as an Alpine overlay. Export JSON to keep a portable copy. A share link includes the entire recipe.</p><h3>03　Boot a virtual machine</h3><p>Attach the ISO as a virtual optical drive. Give graphical sessions 4–8 GB RAM and a compatible virtual display. Boot from CD. Log in locally as root without a password. Keep the VM isolated. Choose Boot in browser for an isolated 32-bit x86 console with a downloadable matching ISO. Use Build ISO for x86-64.</p><code>qemu-system-x86_64 -m 4096 -cdrom glacier.iso -boot d</code><p>Inspect /etc/quantz.json and /var/log/quantz.log for settings and package installation logs.</p><h3>04　Install to disk</h3><p>Attach a blank disk of at least 8 GiB and connect wired DHCP. Boot the ISO and run <code>quantz-install</code> as root. Select the disk by name. Installation erases its entire contents. Set a root password and confirm the final prompt, then shut down and eject the ISO before booting the installed system.</p><h3>05　Publish a remix</h3><p>Save private versions in Library. Publish replaces your single public showcase slot. Opening another recipe copies it into your local draft.</p><a href="https://github.com/Bobdahacker-official/FlintWS/tree/quantz-linux">Source on GitHub ↗</a></article>`,
    );
  else
    main.innerHTML =
      `<div class="hero"><section><canvas id="terrain"></canvas><div class="relative"><h1>Quantz <span>Linux</span></h1><p>Build your own Linux distribution. Choose a desktop, pick your packages, and download a bootable ISO.</p><div class="row">${btn("Builder", "Start building　" + icon("arrow-right"), "", "primary")}${btn("Showcase", "Showcase", "layers")}</div></div></section></div>` +
      section(
        "Starter builds",
        cards(presets.slice(0, 3), "preset"),
        btn("Showcase", "View all " + icon("arrow-right"), "", "accent"),
      );
  paint();
}
function packages(q = "") {
  $("#picked").innerHTML = r.apps
    .map((a) => btn("pkg:" + a, a, "x", "btn chosen !px-2 !py-1 !text-xs"))
    .join("");
  const query = q.trim().toLowerCase();
  $("#packages").innerHTML =
    (query
      ? catalog
          .filter((a) => a.includes(query))
          .sort(
            (a, b) =>
              Number(b.startsWith(query)) - Number(a.startsWith(query)) ||
              a.length - b.length,
          )
      : apps
    )
      .filter((a) => !r.apps.includes(a))
      .slice(0, 75)
      .map((a) =>
        btn(
          "pkg:" + a,
          a,
          r.apps.includes(a) ? "check" : "plus",
          "btn !px-3 !py-2 " + (r.apps.includes(a) ? "chosen" : ""),
        ),
      )
      .join("") || "No packages found";
  icons();
}
function summary() {
  localStorage.draft = JSON.stringify(r);
  $("#summary").innerHTML =
    `<h3 class="truncate">${esc(r.name)}</h3><p class="my-3">Alpine 3.22.8 · x86_64<br>${r.desktop} · ${r.apps.length} added packages<br>${65 + (items.length ? Math.ceil(size() + 0.07) : 0)} MiB · Live ISO</p><p class="mb-5 text-sm">${online() ? "Requires wired DHCP at boot for package installation." : "Offline capable."} Run quantz-install to install to disk.</p>${btn("build", busy ? "Building…" : "Build ISO", "download", "primary w-full")}${btn("preview", "Boot in browser", "monitor", "btn w-full mt-3")}${btn("x64", "Run x86-64 ISO ↗", "", "mt-4 accent")}`;
  icons();
}
const online = () => environment(r).pkgs.length > 0;
function editor() {
  let field = (key, title, max) =>
    "<label>" +
    title +
    '<input data-key="' +
    key +
    '" maxlength="' +
    max +
    '" value="' +
    esc(r[key] ?? "") +
    '"></label>';
  main.innerHTML = section(
    "Image builder",
    `<div class="grid lg:grid-cols-[1fr_345px] gap-6 items-start"><div class="space-y-5 min-w-0"><article><h3>Identity</h3><div class="grid sm:grid-cols-2 gap-x-4">${field("name", "Distribution name", 32)}${field("host", "Hostname", 24)}</div>${field("note", "Showcase description", 140)}<div class="row flex-wrap">Cover ${colors.map((c, i) => '<button aria-label="Cover ' + (i + 1) + '" class="rounded-full size-7 justify-center !text-black" style="background:' + c + '" data-act="color:' + i + '">' + (r.color === c ? icon("check") : "") + "</button>").join("")}</div></article><article><h3>Desktop</h3><div class="row flex-wrap mt-4">${desktops.map((d) => btn("desk:" + d, d, d === "Console" ? "terminal" : "monitor", "btn " + (r.desktop === d ? "chosen" : ""))).join("")}</div></article>${extras(r, btn, field)}<article><h3>System</h3><label>Timezone<select data-key="zone">${zones.map((z) => "<option " + (z === r.zone ? "selected" : "") + ">" + z + "</option>").join("")}</select></label>${["dhcp", "clock"].map((k, i) => '<label class="row"><input type="checkbox" data-key="' + k + '" ' + (r[k] ? "checked" : "") + ">" + (i ? "Synchronize clock via NTP" : "Wired networking via DHCP") + "</label>").join("")}</article></div><article class="lg:sticky top-6 !p-0"><canvas class="w-full" data-art="${colors.indexOf(r.color)}"></canvas><div class="p-5"><div id="summary"></div><div class="grid grid-cols-2 gap-2 mt-3">${btn("save", "Save", "save")}${btn("publish", "Publish", "upload")}${btn("share", "Link", "share-2")}${btn("export", "JSON", "download")}</div><input type="file" hidden id="file" accept=".json">${btn("import", "Import recipe", "upload", "mt-5")}</div></article></div>`,
    btn("Guide", "Guide", "book-open", ""),
  );
  packages();
  summary();
}
function download(data, name) {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([data]));
  a.download = name;
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 60000);
}
function account(register = false) {
  if (state.user) return modal("@" + state.user, btn("logout", "Sign out"));
  modal(
    register ? "Create account" : "Sign in",
    `<form data-auth="${register ? "register" : "login"}"><label>Username<input required name="name" autocomplete="username" pattern="[a-z0-9_]{3,24}" placeholder="3–24 lowercase letters, digits or _"></label><label>Password<input type="password" required name="password" minlength="10" autocomplete="${register ? "new" : "current"}-password" placeholder="10 characters minimum"></label><button class="primary w-full">${register ? "Create account" : "Sign in"}</button></form>${btn(register ? "account" : "register", register ? "Already registered? Sign in" : "Create an account", "", "mt-5 accent")}`,
  );
}
function error(e) {
  if (dialog.open) $("[role=alert]").textContent = e.message;
  else notice(e.message);
}
document.onsubmit = async (e) => {
  e.preventDefault();
  try {
    await api(
      e.target.dataset.auth,
      Object.fromEntries(new FormData(e.target)),
    );
    dialog.close();
    render();
    notice("Signed in as " + state.user);
  } catch (e) {
    error(e);
  }
};
document.oninput = (e) => {
  let t = e.target;
  if (t.dataset.key) {
    r = { ...r, [t.dataset.key]: t.type === "checkbox" ? t.checked : t.value };
    if (
      !t.value &&
      ["username", "version", "author", "fullname", "welcome"].includes(
        t.dataset.key,
      )
    )
      delete r[t.dataset.key];
    if (t.dataset.key === "autologin") {
      render();
      return;
    }
    summary();
  }
  if (t.id === "query") packages(t.value);
};
document.onchange = async (e) => {
  if (["wallpaper", "media"].includes(e.target.id)) {
    try {
      await addFiles([...e.target.files], e.target.id === "wallpaper");
      $("#uploads").innerHTML = mediaList(btn);
      summary();
    } catch (err) {
      notice(err.message);
    } finally {
      e.target.value = "";
    }
    return;
  }
  if (e.target.id === "file")
    try {
      let file = e.target.files[0];
      if (file.size > 16384) throw Error();
      let data = JSON.parse(await file.text());
      if (!valid(data)) throw Error();
      clearFiles();
      r = data;
      render();
    } catch {
      notice("Invalid recipe");
    }
};
document.onclick = async (e) => {
  let act = e.target.closest("[data-act]")?.dataset.act;
  if (!act) return;
  let [a, v] = act.split(":");
  try {
    if (["Builder", "Guide", "Showcase"].includes(a)) location.hash = a;
    else if (a === "close") dialog.close();
    else if (a === "account" || a === "register") account(a === "register");
    else if (["preset", "saved", "shared"].includes(a)) {
      clearFiles();
      r = structuredClone(
        a === "preset"
          ? presets[v]
          : (a === "saved" ? state.recipes : gallery)[v].recipe,
      );
      location.hash = "Builder";
    } else if (a === "desk" || a === "color") {
      if (a === "desk") r.desktop = v;
      else r.color = colors[v];
      render();
    } else if (a === "x64") {
      modal(
        "Boot x86-64",
        '<p>Build ISO downloads the 64-bit image. Open QEMU-WASM Studio, create a VM and choose that ISO as its CD. Use a browser with shared WebAssembly memory64 support.</p><a class="primary my-4" target="_blank" rel="noopener noreferrer" href="https://geofss.github.io/qemu-WASM/">Open QEMU-WASM Studio ↗</a><p>Or run locally with QEMU</p><code>qemu-system-x86_64 -m 4096 -boot d -cdrom ' +
          esc(r.host) +
          ".iso</code>",
      );
    } else if (a === "drop") {
      URL.revokeObjectURL(items.splice(Number(v), 1)[0].url);
      $("#uploads").innerHTML = mediaList(btn);
      summary();
    } else if (a === "reset") {
      if (confirm("Reset the current draft and remove attached files?")) {
        clearFiles();
        r = structuredClone(presets[0]);
        render();
      }
    } else if (["pack", "clear", "bulk"].includes(a)) {
      const more =
        a === "clear"
          ? []
          : (a === "pack" ? packs[v] : $("#bulk").value)
              .trim()
              .split(/[,\s]+/)
              .filter(Boolean);
      const missing = more.filter((n) => !catalog.includes(n));
      if (missing.length)
        throw Error("Unknown packages — " + missing.slice(0, 5).join(", "));
      const selected = a === "clear" ? [] : [...new Set([...r.apps, ...more])];
      if (selected.length > 250) throw Error("Choose up to 250 packages");
      r.apps = selected;
      $("#bulk").value = "";
      packages($("#query").value);
      summary();
    } else if (a === "pkg") {
      if (!r.apps.includes(v) && r.apps.length >= 250)
        return notice("Choose up to 250 packages");
      r.apps = r.apps.includes(v)
        ? r.apps.filter((x) => x !== v)
        : [...r.apps, v];
      packages($("#query").value);
      summary();
    } else if (a === "import") $("#file").click();
    else if (["remove", "logout", "unpublish"].includes(a)) {
      await api(a, { id: v });
      dialog.close();
      await route();
    } else if (!valid(r))
      notice(
        "Check the distribution name, lowercase hostname, username and advanced fields. Avoid colons in names and welcome text.",
      );
    else if (a === "manifest")
      download(
        environment(r).pkgs.sort().join("\n") + "\n",
        r.host + "-packages.txt",
      );
    else if (a === "preview") await preview(r, dialog, modal, download);
    else if (a === "export")
      download(JSON.stringify(r, null, 2), r.host + ".json");
    else if (a === "share") {
      await navigator.clipboard.writeText(
        location.origin + "/#recipe=" + encodeURIComponent(JSON.stringify(r)),
      );
      notice("Remix link copied");
    } else if (a === "publish" || a === "save" || a === "confirm") {
      if (!state.user) return account();
      if (a === "publish")
        return modal(
          "Publish to showcase?",
          '<p class="mb-5">Everyone can see and remix this recipe, including its hostname. This replaces your previous public recipe.</p>' +
            btn("confirm", "Publish publicly"),
        );
      await api(a === "confirm" ? "publish" : "save", { recipe: r });
      dialog.close();
      if (a === "confirm") location.hash = "Showcase";
      else notice("Version saved");
    } else if (a === "build" && !busy) {
      if (online() && !r.dhcp) return notice("Enable DHCP for online packages");
      busy = true;
      summary();
      const config = structuredClone(r),
        attached = items.slice();
      try {
        let res = await fetch("/base.iso");
        if (!res.ok) throw Error("Base download failed");
        let iso = await attach(
            await build(await res.arrayBuffer(), config),
            attached,
          ),
          sum = await hash(iso);
        download(iso, config.host + ".iso");
        modal(
          "ISO assembled",
          '<p class="mb-4">Boot ' +
            config.host +
            ".iso in an x86-64 VM. Log in as root with no password. Run quantz-install to install to a blank disk.</p>SHA-256<br><code>" +
            sum +
            "</code>",
        );
      } finally {
        busy = false;
        if ($("#summary")) summary();
      }
    }
  } catch (e) {
    error(e);
  }
};
async function route() {
  page = location.hash.slice(1);
  if (page.startsWith("recipe=")) {
    try {
      let data = JSON.parse(decodeURIComponent(page.slice(7)));
      if (!valid(data)) throw Error();
      clearFiles();
      r = data;
      page = "Builder";
      history.replaceState(null, "", "#Builder");
    } catch {
      notice("Invalid link");
    }
  }
  scrollTo(0, 0);
  render();
  if (page === "Showcase")
    try {
      await api("gallery");
      render();
    } catch (e) {
      error(e);
    }
}
window.onhashchange = route;
route();
api()
  .then(() => {
    if (page === "Library" || page === "Showcase") render();
  })
  .catch(() => {});
