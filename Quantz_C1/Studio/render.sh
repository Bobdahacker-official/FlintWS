#!/bin/bash
set -euo pipefail
blender -b -t 2 --python-exit-code 1 -P model.py
for mode in full bare ports rear case silicon exploded storage; do
    PX=1520 SAMPLES=14 MODES="$mode" blender -b -t 3 --python-exit-code 1 -P renders.py
    python3 finish.py "$mode-photo.png"
done
for mode in full bare case; do
    MODES='' SHEET="$mode" blender -b -t 2 --python-exit-code 1 -P renders.py
    python3 sheet.py "$mode-six.png"
done
mkdir -p ../Hardware/gallery
cp -- *-photo.webp *-six.webp ../Hardware/gallery/
