#!/bin/bash
set -eu
work=$(mktemp -d)
trap 'rm -f "$work/serial" "$work/test.iso"; rmdir "$work"' EXIT
node test.mjs "${1:-dist/base.iso}" "$work/test.iso"
timeout 160 qemu-system-x86_64 -m 1024 -nic none -cdrom "$work/test.iso" -display none -serial stdio -no-reboot >"$work/serial" 2>&1 || test "$?" = 124
grep -F "Quantz ready: quantz-test" "$work/serial"
grep -F "quantz-test login:" "$work/serial"
