#!/bin/bash
# Replay the frozen routing session in a new, independent directory.
set -euo pipefail
cd "$(dirname "$0")"
dst=${1:?Pass a fresh destination directory}
mkdir "$dst"
cp -r *.py *.json *.cpp *.sh Quantz.pretty Quantz.kicad_sym *-lib-table pre.kicad_pcb quantz.ses quantz.dsn "$dst/"
cd "$dst"
mkdir docs
py=${KICAD_PYTHON:-/usr/bin/python3}
g++ -O3 -shared -fPIC -std=c++17 path.cpp -o path.so
export QUANTZ_SOLVER="$PWD/path.so"
for f in build finish close guard wireless schematic; do "$py" "$f.py"; done
kicad-cli sch export pdf -o docs/schematic.pdf quantz_m1.kicad_sch
kicad-cli sch export netlist --format kicadsexpr -o docs/schematic.net quantz_m1.kicad_sch
kicad-cli sch erc --exit-code-violations -o docs/erc.txt quantz_m1.kicad_sch
for f in link models lettering; do "$py" "$f.py"; done
bash manufacture.sh
"$py" compare.py | tee docs/netlist_diff.txt
"$py" production.py
"$py" geometry.py > docs/geometry.txt
"$py" padmap.py
"$py" pinout.py
