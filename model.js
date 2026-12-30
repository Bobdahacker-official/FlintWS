import { catalog } from "./catalog.js";
const known = new Set(catalog);
export const desktops = [
  "Console",
  "Xfce",
  "MATE",
  "LXQt",
  "Openbox",
  "i3",
  "Fluxbox",
  "IceWM",
  "Awesome",
  "Custom",
];
export const apps =
  "git curl nano vim tmux htop bash python3 nodejs npm gcc make g++ go rust cargo neovim fish ripgrep jq rsync firefox chromium gimp inkscape libreoffice vlc audacity blender fastfetch btop openssh-client-default tcpdump bind-tools mc zip unzip".split(
    " ",
  );
export const colors = [
  "#bcfa65",
  "#80ceff",
  "#ff9976",
  "#c1a3ff",
  "#ffce62",
  "#70ebcf",
];
export const zones = [
  "UTC",
  "Europe/London",
  "Europe/Berlin",
  "America/New_York",
  "America/Los_Angeles",
  "Asia/Tokyo",
  "Asia/Kolkata",
  "Australia/Sydney",
];
export function valid(r) {
  return (
    r &&
    typeof r === "object" &&
    !Array.isArray(r) &&
    Object.entries(choices).every(
      ([key, values]) => r[key] === undefined || values.includes(r[key]),
    ) &&
    (r.username === undefined ||
      (typeof r.username === "string" &&
        /^[a-z][a-z0-9_-]{0,23}$/.test(r.username) &&
        ![
          "root",
          "daemon",
          "bin",
          "nobody",
          "mail",
          "ftp",
          "sys",
          "operator",
          "guest",
          "adm",
          "www-data",
          "lp",
          "sync",
          "games",
        ].includes(r.username))) &&
    (r.volume === undefined ||
      (typeof r.volume === "string" &&
        /^[a-zA-Z0-9 _-]{0,32}$/.test(r.volume))) &&
    (r.version === undefined ||
      (typeof r.version === "string" &&
        /^[a-zA-Z0-9._-]{0,24}$/.test(r.version))) &&
    ["author", "welcome", "fullname"].every(
      (k) =>
        r[k] === undefined ||
        (typeof r[k] === "string" && /^[^\x00-\x1f:]{0,96}$/.test(r[k])),
    ) &&
    ["sound", "printing", "autologin", "verbose", "serial"].every(
      (k) => r[k] === undefined || typeof r[k] === "boolean",
    ) &&
    JSON.stringify(r).length < 14000 &&
    /^[a-zA-Z0-9][a-zA-Z0-9 ._-]{0,31}$/.test(r.name) &&
    typeof r.name === "string" &&
    typeof r.host === "string" &&
    /^[a-z][a-z0-9-]{0,23}$/.test(r.host) &&
    desktops.includes(r.desktop) &&
    colors.includes(r.color) &&
    zones.includes(r.zone) &&
    Array.isArray(r.apps) &&
    r.apps.length <= 250 &&
    r.apps.every((a) => known.has(a)) &&
    typeof r.note === "string" &&
    r.note.length <= 140 &&
    typeof r.dhcp === "boolean" &&
    typeof r.clock === "boolean"
  );
}
export const choices = {
  wm: ["Openbox", "i3", "Fluxbox", "IceWM", "Awesome"],
  terminal: ["xterm", "xfce4-terminal", "alacritty"],
  manager: ["pcmanfm", "thunar", "None"],
  panel: ["None", "tint2"],
  shell: ["ash", "bash", "zsh", "fish"],
  keyboard: [
    "us",
    "gb",
    "de",
    "fr",
    "es",
    "it",
    "br",
    "jp",
    "in",
    "se",
    "pl",
    "ca",
  ],
  theme: ["Adwaita", "Adwaita-dark"],
  startup: ["None", "Terminal", "Firefox", "Files", "Loop video"],
  delay: ["1", "2", "3", "5", "10", "15", "30"],
  graphics: ["Default", "Compatibility"],
  editor: ["vi", "nano", "vim", "neovim"],
  font: ["10", "11", "12", "14", "16"],
};
export const packs = {
  Developer:
    "git curl bash gcc make g++ cmake python3 nodejs npm neovim jq ripgrep",
  Studio: "gimp inkscape krita blender kdenlive audacity obs-studio",
  Office: "libreoffice firefox thunderbird evince hunspell",
  Media: "mpv vlc ffmpeg audacity yt-dlp",
  Recovery: "gparted e2fsprogs dosfstools rsync smartmontools testdisk",
  Minimal: "nano htop tmux zip unzip curl",
};
export const option = (r, k) => r[k] ?? choices[k][0];
