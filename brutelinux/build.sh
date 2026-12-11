#!/bin/bash
set -euo pipefail
umask 022
export LC_ALL=C
src=$(cd -- "$(dirname -- "$0")" && pwd)
destination=$(realpath -m "${1:-$src/brutelinux.iso}")
cache=$(realpath -m "${BRUTE_CACHE:-$src/work}")
mkdir -p "$cache" "$(dirname "$destination")"
cp "$src/apt-local" "$cache/apt-local"
cd "$cache"

if [[ ${BRUTE_USE_DOWNLOAD_CACHE:-0} != 1 ]]; then
    ./apt-local "$PWD/hostpkgs" update
    ./apt-local "$PWD/hostpkgs" -dy install qemu-system-x86 xorriso isolinux syslinux-common e2fsprogs
    ./apt-local "$PWD/guestpkgs" -dy install linux-image-amd64 dash bash coreutils diffutils findutils grep sed gawk \
        tar xz-utils gzip gcc make libc6-dev linux-libc-dev pkgconf libx11-dev libxft-dev \
        libxinerama-dev libnl-3-dev libnl-genl-3-dev libssl-dev kmod mount passwd login e2fsprogs
    mkdir -p upstream
    (cd upstream && ../apt-local "$PWD" source --download-only dwm wpa mpg123)
fi

stage=$(mktemp -d "$cache/stage.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
hostroot=$stage/host
root=$stage/root
kernel=$stage/kernel
iso=$stage/iso
mkdir -p "$hostroot" "$root" "$kernel" "$iso/isolinux" "$stage/vault"
for package in hostpkgs/*.deb; do dpkg-deb -x "$package" "$hostroot"; done
for package in guestpkgs/*.deb; do
    case "${package##*/}" in
        linux-image-6*.deb) dpkg-deb -x "$package" "$kernel" ;;
        linux-image-*.deb|apt_*.deb|dpkg_*.deb|initramfs-tools*.deb|systemd*.deb|udev_*.deb) ;;
        *) dpkg-deb -x "$package" "$root" ;;
    esac
done
rm -rf "$root/etc/apt" "$root/var/lib/apt" "$root/var/lib/dpkg" "$root/var/cache/apt"
rm -rf "$root/etc/dpkg" "$root/etc/update-motd.d"
rm -f "$root/etc/issue" "$root/etc/issue.net" "$root/etc/motd"
find "$root" -type f \( -perm -4000 -o -perm -2000 \) -exec chmod a-s {} +
find "$root" -type d -exec chmod go-w {} +
for link in bin sbin lib lib64; do ln -s "usr/$link" "$root/$link"; done
mkdir -p "$root"/{dev,proc,sys,run,tmp,root,home/guest,mnt,usr/libexec}
chmod 0700 "$root/root" "$root/home/guest"
chmod 1777 "$root/tmp"
ln -s gcc "$root/usr/bin/cc"
ln -s gawk "$root/usr/bin/awk"

cat > "$root/etc/passwd" <<'ACCOUNTS'
root:x:0:0:root:/root:/bin/sh
guest:x:1000:1000:guest:/home/guest:/bin/sh6
ACCOUNTS
cat > "$root/etc/group" <<'GROUPS'
root:x:0:
tty:x:5:
guest:x:1000:
GROUPS
cat > "$root/etc/shadow" <<'PASSWORDS'
root:!:20000:0:99999:7:::
guest:!:20000:0:99999:7:::
PASSWORDS
chmod 0600 "$root/etc/shadow"
printf '/bin/sh\n/bin/sh6\n' > "$root/etc/shells"
printf 'passwd: files\ngroup: files\nshadow: files\nhosts: files dns\n' > "$root/etc/nsswitch.conf"
printf '127.0.0.1 localhost brutelinux\n::1 localhost\n' > "$root/etc/hosts"
printf 'auth required pam_unix.so\n' > "$root/etc/pam.d/common-auth"
printf 'account required pam_unix.so\n' > "$root/etc/pam.d/common-account"
printf 'password required pam_unix.so yescrypt\n' > "$root/etc/pam.d/common-password"
printf 'session required pam_unix.so\n' > "$root/etc/pam.d/common-session"
cat > "$root/etc/pam.d/login" <<'PAM'
@include common-auth
@include common-account
@include common-password
@include common-session
PAM
cat > "$root/etc/pam.d/other" <<'PAM'
auth required pam_deny.so
account required pam_deny.so
password required pam_deny.so
session required pam_deny.so
PAM
printf 'brutelinux\n' > "$root/etc/hostname"
cp "$src/init" "$root/init"
payload=$root/root/.puzzle
mkdir -m 0700 "$payload"
install -m 0700 "$src/layout" "$root/usr/libexec/brute-layout"
cp "$cache"/upstream/{dwm_6.5.orig.tar.gz,wpa_2.10.orig.tar.xz,mpg123_1.32.10.orig.tar.xz} "$payload/"

flags=(-std=c17 -O2 -Wall -Wextra -Werror -D_FORTIFY_SOURCE=3 -fstack-protector-strong)
hash=$(openssl passwd -6 -salt BruteLinux2004 root)
printf '#define ROOT_HASH "%s"\n' "$hash" > "$stage/password.h"
gcc "${flags[@]}" "$src/sh6.c" -o "$root/usr/bin/sh6"
gcc "${flags[@]}" "$src/session.c" -o "$root/usr/libexec/brute-session"
gcc "${flags[@]}" -I"$stage" "$src/control.c" -o "$root/usr/libexec/brute-control"
mounter=$payload/loader
mkdir -p "$(dirname "$mounter")"
gcc "${flags[@]}" "$src/mounter.c" -o "$mounter"
chmod 4755 "$root/usr/libexec/brute-control" "$mounter"
gcc "${flags[@]}" -shared -fPIC "$src/libben.c" -o "$stage/vault/libben.so"

host_exec() {
    "$hostroot/usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2" \
        --library-path "$hostroot/usr/lib/x86_64-linux-gnu" "$@"
}

vault=$payload/image
mkdir -p "$(dirname "$vault")"
truncate -s 16M "$vault"
host_exec "$hostroot/usr/sbin/mke2fs" -q -t ext4 -b 4096 -E root_owner=0:0 \
    -L CATALOGUE "$vault"
printf 'write %s /libben.so\nset_inode_field /libben.so uid 0\nset_inode_field /libben.so gid 0\n' \
    "$stage/vault/libben.so" > "$stage/vault.commands"
host_exec "$hostroot/usr/sbin/debugfs" -w -f "$stage/vault.commands" "$vault"
host_exec "$hostroot/usr/sbin/e2fsck" -fn "$vault"
truncate -s 16M "$payload/blank"
host_exec "$hostroot/usr/sbin/mke2fs" -q -t ext4 -b 4096 -E root_owner=0:0 "$payload/blank"
chmod 0444 "$vault" "$payload/blank"

kernels=("$kernel"/boot/vmlinuz-*)
[[ ${#kernels[@]} == 1 && -f ${kernels[0]} ]]
version=${kernels[0]##*/vmlinuz-}
modules=$kernel/usr/lib/modules/$version
guest_modules=$root/usr/lib/modules/$version
mkdir -p "$guest_modules"
cp "$modules"/modules.builtin{,.modinfo} "$guest_modules/"
for module in drivers/block/loop fs/ext4/ext4 fs/jbd2/jbd2 fs/mbcache lib/crc16 crypto/crc32c_generic; do
    install -D -m 0644 "$modules/kernel/$module.ko.xz" "$guest_modules/kernel/$module.ko.xz"
done
find "$guest_modules/kernel" -name '*.ko.xz' -printf '%P\n' |
    sort | sed -e 's/^/kernel\//' -e 's/\.xz$//' > "$guest_modules/modules.order"
"$root/usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2" \
    --library-path "$root/usr/lib/x86_64-linux-gnu" "$root/usr/sbin/depmod" -b "$root" "$version"

cp "${kernels[0]}" "$iso/vmlinuz"
python3 "$src/newc.py" "$root" | zstd -q -T2 -10 -o "$iso/rootfs.zst"
cp "$hostroot/usr/lib/ISOLINUX/isolinux.bin" "$iso/isolinux/"
cp "$hostroot/usr/lib/syslinux/modules/bios/ldlinux.c32" "$iso/isolinux/"
cat > "$iso/isolinux/isolinux.cfg" <<'BOOT'
DEFAULT linux
PROMPT 0
TIMEOUT 1
NOESCAPE 1
LABEL linux
    KERNEL /vmlinuz
    INITRD /rootfs.zst
    APPEND quiet loglevel=0 console=ttyS0,115200 rdinit=/init panic=-1
BOOT
host_exec "$hostroot/usr/bin/xorriso" -as mkisofs -V BRUTELINUX \
    -isohybrid-mbr "$hostroot/usr/lib/ISOLINUX/isohdpfx.bin" \
    -b isolinux/isolinux.bin -c isolinux/boot.cat -no-emul-boot \
    -boot-load-size 4 -boot-info-table -o "$stage/brutelinux.iso" "$iso"
mv "$stage/brutelinux.iso" "$destination"
printf 'Built %s\n' "$destination"
