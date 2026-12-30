export const desktops = ["Console", "Xfce", "MATE", "LXQt"];
export const apps =
  "git curl nano vim tmux htop bash python3 nodejs npm gcc make g++ go rust cargo neovim fish ripgrep jq rsync firefox chromium gimp inkscape libreoffice vlc audacity blender fastfetch btop openssh-client tcpdump bind-tools nmap-ncat mc zip unzip"
    .replace(" nmap-ncat", "")
    .split(" ");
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
    /^[a-zA-Z0-9][a-zA-Z0-9 ._-]{0,31}$/.test(r.name) &&
    typeof r.name === "string" &&
    typeof r.host === "string" &&
    /^[a-z][a-z0-9-]{0,23}$/.test(r.host) &&
    desktops.includes(r.desktop) &&
    colors.includes(r.color) &&
    zones.includes(r.zone) &&
    Array.isArray(r.apps) &&
    r.apps.length <= apps.length &&
    r.apps.every((a) => apps.includes(a)) &&
    typeof r.note === "string" &&
    r.note.length <= 140 &&
    typeof r.dhcp === "boolean" &&
    typeof r.clock === "boolean"
  );
}
