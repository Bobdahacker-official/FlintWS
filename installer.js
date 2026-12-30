export const installer = `#!/bin/sh
set -eu
[ "$(id -u)" = 0 ] || { echo 'Log in as root first.'; exit 1; }
[ ! -f /etc/quantz-installed ] || { echo "Already installed"; exit 1; }
echo 'Quantz Linux | permanent installation'
echo 'The selected disk will be completely erased. Back up its files first.'
echo 'Use an empty virtual disk of at least 8 GiB. Wired internet is required.'
eligible() {
  [ -b "/dev/$1" ] || return 1
  [ "$(cat /sys/block/$1/ro)" = 0 ] || return 1
  [ "$(cat /sys/block/$1/size)" -ge 16777216 ] || return 1
  ! grep -q "^/dev/$1" /proc/mounts || return 1
  ! grep -q "^/dev/$1" /proc/swaps || return 1
  for d in /sys/block/"$1"/holders/* /sys/block/"$1"/*/holders/*; do
    [ ! -e "$d" ] || return 1
  done
  return 0
}
choices=""
for path in /sys/block/sd? /sys/block/vd? /sys/block/nvme*n* /sys/block/xvd?; do
  dev=$(basename "$path")
  eligible "$dev" || continue
  choices="$choices $dev"
  echo "$dev  $(( $(cat "$path/size") / 2097152 )) GiB  $(cat "$path/device/model" 2>/dev/null || true)"
done
[ -n "$choices" ] || { echo 'No suitable unmounted disk found.'; exit 1; }
printf 'Target disk name (blank cancels): '
read -r target
case " $choices " in *" $target "*) [ -n "$target" ] || exit 1;; *) echo 'Cancelled'; exit 1;; esac
case "$target" in *[!a-z0-9]*) exit 1;; esac
eligible "$target" || exit 1
printf 'Type ERASE %s to proceed: ' "$target"
read -r answer
[ "$answer" = "ERASE $target" ] || { echo 'Cancelled'; exit 1; }
for repo in main community; do
  url="https://dl-cdn.alpinelinux.org/alpine/v3.22/$repo"
  grep -Fxq "$url" /etc/apk/repositories || echo "$url" >>/etc/apk/repositories
done
apk update || { echo 'Check network connectivity'; exit 1; }
echo 'Choose a root password for the installed system.'
passwd root
eligible "$target" || exit 1
trap 'rm -f /etc/quantz-installed' EXIT
touch /etc/quantz-installed
unset ERASE_DISKS
setup-disk -m sys -k virt -s 0 "/dev/$target"
echo 'Installed. Shut down, eject the ISO and boot from the disk.'
`;
