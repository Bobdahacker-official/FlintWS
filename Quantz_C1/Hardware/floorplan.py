"""KiCad 9 mechanical layout. F.Fab and B.Fab rectangles are component limits."""

from pathlib import Path
import csv, os, math, pcbnew as k
from layout import parts, mounts, buttons, W, D

os.chdir(Path(__file__).resolve().parent)
board = k.BOARD()
board.SetCopperLayerCount(8)


def pos(x, y):
    return k.VECTOR2I_MM(80 + x, 150 - y)


def line(a, b, layer=k.Edge_Cuts, arc=None):
    obj = k.PCB_SHAPE(board)
    obj.SetLayer(layer)
    obj.SetWidth(k.FromMM(0.1))
    if arc:
        obj.SetShape(k.SHAPE_T_ARC)
        obj.SetArcGeometry(pos(*a), pos(*arc), pos(*b))
    else:
        obj.SetShape(k.SHAPE_T_SEGMENT)
        obj.SetStart(pos(*a))
        obj.SetEnd(pos(*b))
    board.Add(obj)


def text(x, y, label, layer=k.F_SilkS, size=1):
    t = k.PCB_TEXT(board)
    t.SetText(label)
    t.SetTextSize(k.VECTOR2I_MM(size, size))
    t.SetTextThickness(k.FromMM(0.15))
    t.SetLayer(layer)
    t.SetMirrored(layer in (k.B_Fab, k.B_SilkS))
    t.SetPosition(pos(x, y))
    board.Add(t)


r = 3
v = r - r / math.sqrt(2)
for x, y, s, t in [(0, 0, 1, 1), (W, 0, -1, 1), (W, D, -1, -1), (0, D, 1, -1)]:
    line((x + s * r, y), (x, y + t * r), arc=(x + s * v, y + t * v))
for x in [0, W]:
    line((x, r), (x, D - r))
for y in [0, D]:
    line((r, y), (W - r, y))


def footprint(ref, lib, name, x, y):
    f = k.FootprintLoad("/usr/share/kicad/footprints/" + lib + ".pretty", name)
    f.SetFPID(k.LIB_ID(lib, name))
    f.SetReference(ref)
    f.SetPosition(pos(x, y))
    f.Value().SetVisible(False)
    f.Reference().SetVisible(False)
    board.Add(f)
    return f


for i, (x, y) in enumerate(mounts):
    footprint("MH" + str(i + 1), "MountingHole", "MountingHole_3.2mm_M3", x, y)
head = footprint(
    "J9", "Connector_PinHeader_2.54mm", "PinHeader_2x20_P2.54mm_Vertical", 104.73, 72.13
)
nets = {}
for row in csv.DictReader(open("gpio.csv")):
    n = row["signal"]
    if n not in nets:
        nets[n] = k.NETINFO_ITEM(board, n)
        board.Add(nets[n])
    head.FindPadByNumber(row["pin"]).SetNet(nets[n])
    i = int(row["pin"]) - 1
    for side in [k.F_SilkS, k.B_SilkS]:
        text(
            101 if i % 2 == 0 else 111,
            72.13 - (i // 2) * 2.54,
            n.replace("GPIO", ""),
            side,
            0.82,
        )
for ref, name, x, y, z, w, d, h in parts:
    if ref == "J9":
        continue
    layer = k.F_Fab if z >= 0 else k.B_Fab
    p = [
        (x + a * w / 2, y + b * d / 2) for a, b in [(-1, -1), (-1, 1), (1, 1), (1, -1)]
    ]
    for a, b in zip(p, p[1:] + p[:1]):
        line(a, b, layer)
    text(x, y, ref + " " + name, layer, min(0.95, 1.25 * w / len(name + " " + ref)))
for ref, name, y, width in buttons:
    text(116, y, name, k.F_Fab)
text(56, 58, "QUANTZ   C1", k.F_SilkS, 2.5)
text(56, 50, "MECHANICAL LAYOUT ONLY", k.F_SilkS, 1.3)
text(56, 45, "NO ROUTING", k.F_SilkS, 1.3)
k.SaveBoard("C1-floorplan.kicad_pcb", board)
