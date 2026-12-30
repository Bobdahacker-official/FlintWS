import { choices, option, packs } from "./model.js";
import { catalog } from "./catalog.js";
import { mediaName } from "./media.js";
export const items = [];
export function clearFiles() {
  for (const item of items) URL.revokeObjectURL(item.url);
  items.length = 0;
}
export async function addFiles(input, wallpaper = false) {
  const fresh = [];
  for (let file of input) {
    let name = mediaName(file.name);
    if (
      !file.size ||
      !name ||
      (name === "wallpaper.png" && !wallpaper) ||
      ([...items, ...fresh].some((x) => x.name === name) && !wallpaper)
    )
      throw Error("Use unique, nonempty filenames. wallpaper.png is reserved.");
    if (wallpaper) {
      const img = await createImageBitmap(file);
      const canvas = document.createElement("canvas"),
        scale = Math.min(1, 3840 / Math.max(img.width, img.height));
      canvas.width = Math.max(1, img.width * scale);
      canvas.height = Math.max(1, img.height * scale);
      canvas.getContext("2d").drawImage(img, 0, 0, canvas.width, canvas.height);
      img.close();
      name = "wallpaper.png";
      file = await new Promise((resolve) =>
        canvas.toBlob(resolve, "image/png"),
      );
    }
    fresh.push({ file, name });
  }
  let next = [
    ...items.filter((x) => !wallpaper || x.name !== "wallpaper.png"),
    ...fresh,
  ];
  if (next.length > 64 || size(next) > 128)
    throw Error("Limit is 64 files and 128 MiB");
  if (wallpaper)
    for (const x of items)
      if (x.name === "wallpaper.png") URL.revokeObjectURL(x.url);
  for (const x of fresh) x.url = URL.createObjectURL(x.file);
  items.splice(0, items.length, ...next);
}
export const size = (list = items) =>
  list.reduce((a, b) => a + b.file.size, 0) / 1048576;
export function mediaList(btn) {
  return items
    .map(
      ({ name, file, url }, i) =>
        `<div class="row mt-3"><div class="min-w-0 grow"><p class="truncate">${name} · ${(file.size / 1048576).toFixed(2)} MiB</p>${file.type.startsWith("image/") ? '<img class="rounded mt-2 max-h-32" src="' + url + '">' : file.type.startsWith("video/") ? '<video class="rounded mt-2 max-h-44" src="' + url + '" controls></video>' : file.type.startsWith("audio/") ? '<audio class="w-full" src="' + url + '" controls></audio>' : ""}</div>${btn("drop:" + i, "Remove", "trash-2", "text-xs")}</div>`,
    )
    .join("");
}
export function extras(r, btn, field) {
  const select = (key, title) =>
    "<label>" +
    title +
    '<select data-key="' +
    key +
    '">' +
    choices[key]
      .map(
        (x) =>
          "<option " +
          (option(r, key) === x ? "selected" : "") +
          ">" +
          x +
          "</option>",
      )
      .join("") +
    "</select></label>";
  const toggle = (k, title) =>
    '<label class="row"><input type="checkbox" data-key="' +
    k +
    '" ' +
    ((r[k] ?? k === "autologin") ? "checked" : "") +
    ">" +
    title +
    "</label>";
  return `<article><h3>Session</h3><div class="grid sm:grid-cols-2 gap-x-4">
${r.desktop === "Custom" ? select("wm", "Window manager") : ""}
${r.desktop !== "Console" ? select("terminal", "Terminal") + select("manager", "File manager") + select("panel", "Extra panel") + select("startup", "Launch on login") + select("theme", "GTK theme") + select("font", "Font size") + select("keyboard", "Keyboard layout") : ""}
${select("shell", "User shell")}${select("editor", "Default editor")}</div>
${r.desktop === "Console" ? "<p>Choose a graphical desktop to customize its session.</p>" : toggle("autologin", "Sign into the desktop automatically") + (r.autologin === false ? "<p>Use a root console to run passwd followed by the local username before signing in.</p>" : "")}</article>
<article><h3>Packages</h3><p class="text-sm my-2">Search ${catalog.length.toLocaleString("en-US")} Alpine x86-64 packages or add a bundle.</p>
<div class="row flex-wrap">${Object.keys(packs)
    .map((k) => btn("pack:" + k, k, "plus", "btn !text-xs !p-2"))
    .join("")}</div>
<div class="row mt-4"><input placeholder="Search the package index" aria-label="Filter packages" id="query">${btn("clear", "Clear all", "", "text-xs")}</div>
<div class="row flex-wrap mt-3" id="picked"></div><div id="packages" class="row flex-wrap mt-3 max-h-64 overflow-auto"></div>
<details class="mt-4"><summary>Custom package list</summary><p class="mt-2 text-sm">Paste package names separated by commas, spaces or newlines. Up to 250 selections.</p><textarea id="bulk" rows="3" placeholder="git, gcc, python3"></textarea>${btn("bulk", "Add packages", "plus")}</details></article>
<article><h3>Wallpaper & files</h3><p class="mt-2 text-sm">Choose Loop video in Session to play the first MP4, WebM, MKV or MOV at login. Local to this build. Files stay out of saves, links and the showcase. Opening another recipe clears them.</p>
<label>Desktop wallpaper<input id="wallpaper" type="file" accept="image/png,image/jpeg,image/webp"></label>
<label>Images, videos, documents or signed Alpine APKs<input id="media" type="file" multiple></label>
<p class="text-sm">Up to 128 MiB total. Find files in /etc/quantz-files. APKs install at live boot with Alpine signature checks. Only include packages you trust.</p><div id="uploads">${mediaList(btn)}</div></article>
<article><details id="advanced"><summary>Advanced</summary><div class="grid sm:grid-cols-2 gap-x-4">${field("version", "Release version", 24)}${field("author", "Publisher", 64)}${field("username", "Local username (default live)", 24)}${field("fullname", "Display name", 64)}${field("volume", "ISO volume label", 32)}${select("delay", "Boot timeout (seconds)")}${select("graphics", "Graphics mode")}</div>${field("welcome", "Console welcome message", 96)}
${toggle("verbose", "Verbose boot messages")}${toggle("serial", "Serial console (115200 baud)")}${toggle("sound", "PulseAudio and ALSA tools")}${toggle("printing", "CUPS printing service")}
<p class="text-sm">Names appear in the release file or local account. Use lowercase letters and digits for usernames. Anything in a recipe becomes visible when published.</p>
<div class="row flex-wrap mt-4">${btn("manifest", "Package manifest", "download")}${btn("reset", "Reset draft")}</div>
</details></article>`;
}
