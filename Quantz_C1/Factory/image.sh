#!/bin/bash
# Create a portable GPT image from a prepared Debian C1 filesystem, without loop mounts.
set -euo pipefail
[[ $# == 2 && $EUID == 0 ]] || { echo 'Use image.sh ROOTFS NEW.img as root'; exit 2; }
src=$(realpath "$1")
out=$(realpath -m "$2")
[[ -d $src && $src != / && ! -e $out && $out != "$src/"* && $out == *.img ]]
for f in boot/Image boot/quantz-c1.dtb etc/rauc/release.pem etc/fw_env.config usr/lib/quantz/c1.py; do
  [[ -s "$src/$f" ]] || { echo "Missing $f"; exit 1; }
done
for tool in sfdisk truncate mkfs.ext4 dd; do command -v "$tool" >/dev/null; done
work=$(mktemp -d "$(dirname "$out")/build.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/boot" "$work/data/network" "$work/data/home"
chmod 700 "$work/data/network"
cp -a "$src/home/." "$work/data/home/"
cp "$(dirname "$0")/boot.scr" "$work/boot/"
truncate -s 28G "$work/media"
sfdisk "$work/media" <<PART
label: gpt
unit: sectors

start=65536, size=131072, name=C1-BOOT
start=196608, size=20971520, name=C1-A
start=21168128, size=20971520, name=C1-B
start=42139648, size=16515072, name=C1-DATA
PART
fs(){
 local start=$1 meg=$2 label=$3 tree=$4
 truncate -s "${meg}M" "$work/$label"
 mkfs.ext4 -q -F -O ^orphan_file,^metadata_csum_seed -L "$label" -d "$tree" "$work/$label"
 dd if="$work/$label" of="$work/media" bs=1M seek="$start" conv=notrunc,sparse status=none
}
fs 32 64 C1-BOOT "$work/boot"
fs 96 10240 C1-A "$src"
fs 10336 10240 C1-B "$src"
fs 20576 8064 C1-DATA "$work/data"
sfdisk --verify "$work/media"
ln "$work/media" "$out"
sha256sum "$out"
