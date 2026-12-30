import { gzipSync, strToU8 as bytes } from "fflate";
import { valid } from "./model.js";
export async function hash(data) {
  return Array.from(
    new Uint8Array(await crypto.subtle.digest("SHA-256", data)),
    (x) => x.toString(16).padStart(2, "0"),
  ).join("");
}
function tar(files) {
  let out = new Uint8Array(32768),
    p = 0;
  for (let [name, value] of Object.entries(files)) {
    let b = bytes(value),
      h = out.subarray(p, p + 512),
      put = (i, v) => h.set(bytes(v), i);
    put(0, name);
    put(100, name.endsWith(".start") ? "0000755" : "0000644");
    put(108, "0000000");
    put(116, "0000000");
    put(124, b.length.toString(8).padStart(11, "0"));
    put(136, "00000000000");
    put(148, "        ");
    put(156, "0");
    put(257, "ustar");
    put(263, "00");
    if (name.startsWith("etc/runlevels/")) {
      put(156, "2");
      put(157, "/etc/init.d/" + value);
      put(124, "00000000000");
      b = new Uint8Array();
    }
    put(
      148,
      h
        .reduce((a, b) => a + b)
        .toString(8)
        .padStart(6, "0") + "\0 ",
    );
    out.set(b, p + 512);
    p += 512 + Math.ceil(b.length / 512) * 512;
  }
  return gzipSync(out.slice(0, p + 1024));
}
export function overlay(r) {
  if (!valid(r)) throw Error("Invalid configuration");
  let gui = r.desktop !== "Console",
    pkgs = [
      ...r.apps,
      ...(r.zone === "UTC" ? [] : ["tzdata"]),
      ...(gui
        ? [
            "xorg-server",
            "xf86-input-libinput",
            "mesa-dri-gallium",
            "font-dejavu",
            "lightdm",
            "lightdm-gtk-greeter",
            "dbus",
            "elogind",
            "eudev",
            ...{
              Xfce: ["xfce4", "xfce4-terminal"],
              MATE: ["mate-desktop-environment"],
              LXQt: ["lxqt-desktop", "openbox"],
            }[r.desktop],
          ]
        : []),
    ];
  let files = {
    "etc/hostname": r.host + "\n",
    "etc/motd":
      "\n  " +
      r.name +
      "  /  Quantz Linux\n  Live session · changes are temporary\n  Setup log in /var/log/quantz.log\n\n",
    "etc/issue": r.name + " · Quantz Linux · live login as root\n",
    "etc/network/interfaces":
      "auto lo\niface lo inet loopback\n" +
      (r.dhcp ? "auto eth0\niface eth0 inet dhcp\n" : ""),
    "etc/quantz.json": JSON.stringify(r),
    "etc/local.d/quantz.start": `#!/bin/sh
exec >/var/log/quantz.log 2>&1
set -ex
echo "Quantz ready: $(hostname)" >/dev/console
${
  pkgs.length
    ? `for repo in main community; do echo "https://dl-cdn.alpinelinux.org/alpine/v3.22/$repo" >> /etc/apk/repositories; done
apk add --no-cache ${pkgs.join(" ")}
cp /usr/share/zoneinfo/${r.zone} /etc/localtime || true`
    : ""
}
${
  gui
    ? `adduser -D live
addgroup live video
addgroup live input
addgroup live audio
mkdir -p /etc/lightdm/lightdm.conf.d
printf '[Seat:*]\\nautologin-user=live\\nautologin-session=${{ Xfce: "xfce", MATE: "mate", LXQt: "lxqt" }[r.desktop]}\\n' > /etc/lightdm/lightdm.conf.d/50-quantz.conf
setup-devd udev
rc-service dbus start || true
rc-service lightdm start`
    : ""
}
`,
  };
  for (let service of [
    "boot/hostname",
    "boot/networking",
    "default/local",
    ...(r.clock ? ["default/ntpd"] : []),
  ])
    files["etc/runlevels/" + service] = service.split("/")[1];
  return tar(files);
}
export async function build(buf, r) {
  let s = new Uint8Array(buf);
  if (
    (await hash(s)) !==
    "93ccf2243ee4fc19c78063774f92ff3d328390bae76bda5bfeaf42db46ce5059"
  )
    throw Error("Base image checksum mismatch");
  let archive = overlay(r),
    lba = 33200,
    off = lba * 2048;
  if (s.subarray(off, off + archive.length).some(Boolean))
    throw Error("Image layout changed");
  s.set(archive, off);
  // Duplicate the pinned image's regular-file record, retaining Rock Ridge permissions.
  let entry = s.slice(41188, 41320),
    v = new DataView(entry.buffer);
  for (let [i, n] of [
    [2, lba],
    [10, archive.length],
  ]) {
    v.setUint32(i, n, true);
    v.setUint32(i + 4, n);
  }
  entry.set(bytes("Q.APKOVL.TAR.GZ;1"), 33);
  entry.set(bytes("q.apkovl.tar.gz"), 117);
  s.set(entry, 40960 + 686);
  return s;
}
