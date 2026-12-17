#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
for f in OS/{install,confirm,setup,c1-service,build-dtb.sh} Factory/*.sh; do bash -n "$f"; done
python3 Tests/test_c1.py
Tests/boot.sh
python3 Hardware/interfaces.py
python3 Hardware/schematic.py
(cd Hardware && kicad-cli sch erc --exit-code-violations -o ../.build/erc C1.kicad_sch)
OS/build-dtb.sh
SOURCE_DATE_EPOCH=0 mkimage -A arm64 -O linux -T script -C none -n 'Quantz C1 A/B' -d OS/boot.cmd .build/boot.scr
cmp Factory/boot.scr .build/boot.scr
python3 Tests/browser.py
