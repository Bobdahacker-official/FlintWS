import { option } from "./model.js";
const windows = {
  Openbox: ["openbox", "openbox-session"],
  i3: ["i3wm", "i3"],
  IceWM: ["icewm", "icewm-session"],
  Fluxbox: ["fluxbox", "startfluxbox"],
  Awesome: ["awesome", "awesome"],
};
const presets = {
  Xfce: ["xfce4", "startxfce4"],
  MATE: ["mate-desktop-environment", "mate-session"],
  LXQt: ["lxqt-desktop", "startlxqt"],
};
export function environment(r) {
  const opt = (k) => option(r, k),
    name = r.desktop === "Custom" ? opt("wm") : r.desktop,
    gui = name !== "Console";
  const [base, launch] = gui ? presets[name] || windows[name] : [];
  const user = r.username || "live",
    terminal = opt("terminal"),
    fm = opt("manager"),
    panel = opt("panel"),
    shell = opt("shell");
  const pkgs = new Set(r.apps);
  function add(...args) {
    for (let a of args) if (a && a !== "None") pkgs.add(a);
  }
  if (r.zone !== "UTC") add("tzdata");
  if (shell !== "ash") add(shell);
  if (opt("editor") !== "vi") add(opt("editor"));
  if (r.sound) add("pulseaudio", "alsa-utils");
  if (r.printing) add("cups", "cups-openrc");
  if (gui) {
    add(
      "xorg-server",
      "xf86-input-libinput",
      "xf86-video-fbdev",
      "xf86-video-vesa",
      "mesa-dri-gallium",
      "font-dejavu",
      "lightdm",
      "lightdm-openrc",
      "lightdm-gtk-greeter",
      "dbus",
      "dbus-openrc",
      "dbus-x11",
      "elogind",
      "elogind-openrc",
      "eudev",
      "setxkbmap",
      "xauth",
      "xinit",
      "xsetroot",
      "adwaita-icon-theme",
      "feh",
      base,
      terminal,
      fm,
      panel,
    );
    if (name === "LXQt") add("openbox", "pcmanfm-qt");
    if (name === "i3") add("i3status", "dmenu");
    if (opt("startup") === "Loop video") add("mpv");
    if (opt("startup") === "Firefox") add("firefox");
  }
  const start = {
    "Loop video":
      '(for video in /etc/quantz-files/*; do case "$video" in *.mp4|*.webm|*.mkv|*.mov) exec mpv --fullscreen --loop-file=inf "$video";; esac; done)',
    Terminal: terminal,
    Files: fm === "None" ? null : fm,
    Firefox: "firefox",
  }[opt("startup")];
  const session = `#!/bin/sh
export TERMINAL=${terminal}
export GTK_THEME=${opt("theme") === "Adwaita-dark" ? "Adwaita:dark" : "Adwaita"}
setxkbmap ${opt("keyboard")}
xsetroot -solid '${r.color}'
${panel !== "None" ? panel + " &" : ""}
${start ? start + " &" : ""}
if [ -f /etc/quantz-files/wallpaper.png ]; then
  (
   sleep 4
   case "${name}" in
     Xfce) xfconf-query -c xfce4-desktop -l | grep '/last-image$' | while read -r key; do xfconf-query -c xfce4-desktop -p "$key" -s /etc/quantz-files/wallpaper.png; done ;;
     MATE) gsettings set org.mate.background picture-filename /etc/quantz-files/wallpaper.png ;;
     LXQt) pcmanfm-qt --set-wallpaper=/etc/quantz-files/wallpaper.png ;;
     *) feh --bg-fill /etc/quantz-files/wallpaper.png ;;
   esac
  ) &
fi
exec ${launch || "sh"}
`;
  const files = {
    "etc/quantz-session.start": session,
    "etc/quantz-release":
      [r.name, r.version, r.author].filter(Boolean).join(" · ") + "\n",
    "etc/profile.d/quantz-editor.sh":
      "export EDITOR=" +
      (opt("editor") === "neovim" ? "nvim" : opt("editor")) +
      "\n",
    "etc/quantz-user": (r.fullname || user) + "\n",
  };
  if (gui) {
    files["etc/quantz.desktop"] =
      "[Desktop Entry]\nType=Application\nName=Quantz Linux\nExec=/usr/bin/dbus-run-session /etc/quantz-session.start\n";
    files["etc/quantz-sessions/quantz.desktop"] = files["etc/quantz.desktop"];
    files["etc/lightdm/lightdm.conf.d/50-quantz.conf"] =
      "[LightDM]\nsessions-directory=/etc/quantz-sessions:/usr/share/xsessions\n[Seat:*]\nuser-session=quantz\n" +
      (r.autologin === false
        ? ""
        : "autologin-user=" + user + "\nautologin-session=quantz\n");
    files["etc/skel/.config/gtk-3.0/settings.ini"] =
      "[Settings]\ngtk-theme-name=" +
      opt("theme") +
      "\ngtk-font-name=DejaVu Sans " +
      opt("font") +
      "\n";
  }
  const register = gui
    ? "mkdir -p /usr/share/xsessions\ncp /etc/quantz.desktop /usr/share/xsessions/quantz.desktop"
    : "";
  const setup = `if [ -f /etc/quantz-installed ]; then
  ${register}
  cp /etc/quantz-release /etc/issue
  cp /etc/quantz-release /etc/motd
  exit 0
fi
exec >/var/log/quantz.log 2>&1
set -ex
echo "Quantz ready: $(hostname)" >/dev/console
sh /etc/quantz-media.start
${
  pkgs.size
    ? `for repo in main community; do echo "https://dl-cdn.alpinelinux.org/alpine/v3.22/$repo" >> /etc/apk/repositories; done
apk add --no-cache ${Array.from(pkgs).join(" ")}`
    : ""
}
for f in /etc/quantz-files/*.apk; do
 [ -f "$f" ] || continue
 apk add "$f"
done
${r.zone !== "UTC" ? "cp /usr/share/zoneinfo/" + r.zone + " /etc/localtime" : ""}
${r.printing ? "rc-update add cupsd default && rc-service cupsd start || true" : ""}
adduser -D -s "$(command -v ${shell})" -g "$(cat /etc/quantz-user)" ${user}
ln -snf /etc/quantz-files /home/${user}/Media
${
  gui
    ? `addgroup ${user} video
addgroup ${user} input
addgroup ${user} audio
${register}
setup-devd udev
rc-service dbus start || true
rc-update add dbus default
rc-update add lightdm default
rc-service lightdm start`
    : ""
}
`;
  files["etc/quantz-media.start"] = `#!/bin/sh
mkdir -p /etc/quantz-files
for f in /media/*/quantz.tar /media/*/QUANTZ.TAR; do
  [ -f "$f" ] || continue
  tar -xf "$f" -C /etc/quantz-files || exit 1
  break
done
`;
  return { files, setup, pkgs: [...pkgs] };
}
