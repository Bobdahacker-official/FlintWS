#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
iso=${1:-"$here/brutelinux.iso"}
if [ "$#" -gt 0 ]; then
    shift
fi
if [ ! -r "$iso" ]; then
    printf 'Cannot read ISO %s\n' "$iso" >&2
    exit 1
fi
exec qemu-system-x86_64 -machine q35 -m 2048 -smp 2 \
    -display none -monitor none -chardev stdio,id=console,signal=off \
    -serial chardev:console -nic none -boot d -cdrom "$iso" "$@"
