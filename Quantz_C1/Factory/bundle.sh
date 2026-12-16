#!/bin/bash
set -euo pipefail
[[ $# == 5 ]] || { echo 'bundle.sh ROOT.ext4 VERSION SIGNER.pem KEY.pem NEW.raucb'; exit 2; }
[[ $2 =~ ^[0-9]+([.][0-9]+)*$ && -f $1 && ! -e $5 ]]
[[ $(stat -c %s "$1") == 10737418240 ]]
e2fsck -fn "$1"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp --sparse=always "$1" "$work/rootfs.ext4"
cat > "$work/manifest.raucm" <<CFG
[update]
compatible=quantz-c1-a
version=$2
[bundle]
format=verity
[image.rootfs]
filename=rootfs.ext4
CFG
rauc bundle --cert="$3" --key="$4" "$work" "$5"
