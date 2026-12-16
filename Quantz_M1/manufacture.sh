#!/bin/bash
set -euo pipefail
mkdir -p gerbers docs
board=quantz_m1.kicad_pcb
kicad-cli pcb drc --schematic-parity --all-track-errors --exit-code-violations -o docs/drc.txt "$board"
kicad-cli pcb export gerbers --no-x2 --subtract-soldermask -l F.Cu,In1.Cu,In2.Cu,B.Cu,F.Mask,B.Mask,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,Edge.Cuts -o gerbers/ "$board"
kicad-cli pcb export drill --excellon-separate-th --generate-map --map-format pdf -o gerbers/ "$board"
kicad-cli pcb export pos --format csv --units mm --side both -o docs/kicad_positions.csv "$board"
