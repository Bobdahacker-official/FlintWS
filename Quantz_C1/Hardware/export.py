"""Assembly data and routed copper lengths in the C1 KiCad design."""

import csv, os
from collections import defaultdict
from pathlib import Path
import pcbnew as k

os.chdir(Path(__file__).resolve().parent)
b = k.LoadBoard("C1.kicad_pcb")
from integrity import pair_report

pair_report(b, "C1.kicad_pcb")
groups = defaultdict(list)
with open("BOM.csv") as s:
    for r in csv.DictReader(s):
        groups[r["Part or value"], r["Footprint"]].append(r["Reference"])
with open("parts.csv", "w") as s:
    w = csv.writer(s, lineterminator="\n")
    w.writerow(["Quantity", "Part or value", "Footprint", "References"])
    for (value, fp), refs in groups.items():
        w.writerow([len(refs), value, fp, " ".join(refs)])
