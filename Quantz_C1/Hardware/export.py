"""Assembly data and routed copper lengths in the C1 KiCad design."""

import csv, os
from collections import defaultdict
from pathlib import Path
import pcbnew as k

os.chdir(Path(__file__).resolve().parent)
b = k.LoadBoard("C1.kicad_pcb")
l = defaultdict(float)
via = defaultdict(int)
layers = defaultdict(set)
for track in b.GetTracks():
    n = track.GetNetname()
    if isinstance(track, k.PCB_VIA):
        via[n] += 1
    else:
        l[n] += k.ToMM(track.GetLength())
        layers[n].add(b.GetLayerName(track.GetLayer()))
with open("Pairs.csv", "w") as s:
    w = csv.writer(s, lineterminator="\n")
    w.writerow(
        [
            "Positive",
            "Negative",
            "P mm",
            "N mm",
            "Difference mm",
            "P vias",
            "N vias",
            "P layers",
            "N layers",
        ]
    )
    for p in sorted(l):
        if not p.endswith(("_P", "_DP")) or p == "IS_P":
            continue
        n = p[:-1] + ("M" if p.endswith("_DP") else "N")
        assert n in l, n
        w.writerow(
            [
                p,
                n,
                *[f"{v:.3f}" for v in (l[p], l[n], abs(l[p] - l[n]))],
                via[p],
                via[n],
                *[" ".join(sorted(layers[a])) for a in (p, n)],
            ]
        )
groups = defaultdict(list)
with open("BOM.csv") as s:
    for r in csv.DictReader(s):
        groups[r["Part or value"], r["Footprint"]].append(r["Reference"])
with open("parts.csv", "w") as s:
    w = csv.writer(s, lineterminator="\n")
    w.writerow(["Quantity", "Part or value", "Footprint", "References"])
    for (value, fp), refs in groups.items():
        w.writerow([len(refs), value, fp, " ".join(refs)])
