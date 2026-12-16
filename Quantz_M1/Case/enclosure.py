"""Quantz M1 Rev E tooling. Millimetres, PCB top at Z=0, drawing Y grows down."""
from pathlib import Path
import json
import math
import cadquery as cq

out = Path(__file__).resolve().parent
parts = json.loads((out.parent / "parts.json").read_text())
mounts = [(v["x"], v["y"]) for ref, v in parts.items() if ref.startswith("MH")]
assert len(mounts) == 6
base_z = -8.7
seam = -1.9
top = 18.8


def box(x, y, z, w, d, h, radius=0):
    part = cq.Workplane("XY", origin=(x, -y, z)).box(w, d, h, centered=(True, True, False))
    if radius:
        part = part.edges("|Z").fillet(radius)
    return part.val()


def cylinder(x, y, z, r, h):
    return cq.Solid.makeCylinder(r, h, cq.Vector(x, -y, z))


def body(z, height, edge):
    blank = cq.Workplane(obj=box(49.5, 48, z, 106, 103, height, 6))
    return blank.edges(edge).fillet(1.2).val()


# An open tray leaves all horizontal mating paths clear while the PCB is lowered.
tray = body(base_z, seam - base_z, "<Z").cut(box(49.5, 48, -5.6, 101.2, 98.2, 6, 3.6))
lid = body(seam, top - seam, ">Z").cut(box(49.5, 48, -3, 101.2, 98.2, 19.5, 3.6))
# Shallow perimeter relief where the two mouldings meet.
lid = cq.Workplane(obj=lid).faces("<Z").edges().chamfer(.32).val()
for x, y in mounts:
    tray = tray.fuse(cylinder(x, y, -5.7, 2.3, 4.1))
    tray = tray.cut(cylinder(x, y, -9, 1.2, 9))
    # M2 nut trap, 4.3 mm across flats.
    nut = cq.Workplane("XY", origin=(x, -y, -9)).polygon(6, 4.3 / math.cos(math.pi/6)).extrude(2.2)
    tray = tray.cut(nut.val())
    lid = lid.fuse(cylinder(x, y, 0, 2.25, 16.7))
    lid = lid.cut(cylinder(x, y, -.1, 1.18, 20))
    lid = lid.cut(cylinder(x, y, 16.8, 2.25, 3))

# Edge openings reach the seam so the lid lifts vertically past overhanging connectors.
for x, y, width, depth, ceiling in (
    (53.5, -2, 24, 8, 6.5), (82, -2, 19.5, 8, 15),
    (-2, 60, 8, 14.5, 11.5), (-2, 16, 9, 12, 8),
    (-2, 40, 8, 8, 9), (49.6, 98, 19, 9, 5.4),
    (75, 98, 33, 9, 11.5),
):
    lid = lid.cut(box(x, y, -3, width, depth, ceiling + 3))

# Top service windows, probe lanes, status lights, and screwdriver access.
windows = [
    (17,16,25,11), (26,33.27,7,9), (13,60,25,15),
    (36.02,51.21,5.1,64), (96.98,51.21,5.1,64),
    (62.2,10.4,22.5,7), (77,85.2,28,4.5),
    (84.55,66,21,4), (17.5,80,20,4), (94,85.85,6,8.6),
    (86.65,47.5,3,8), (39.67,26.15,3,3),
]
for ref in ("J5", "J6", "J7"):
    windows.append((parts[ref]["x"] + 2.54, 91.65, 9.4, 6))
for x, y, w, d in windows:
    lid = lid.cut(box(x, y, 16, w, d, 4, min(1.1, min(w,d)/3)))
for ref in ("SW1", "SW2", "SW3", "D7"):
    point = parts[ref]
    lid = lid.cut(cylinder(point["x"], point["y"], 16, 2.05, 4))
# Split ventilation banks keep the logo and legends clear.
for center, y0, length, count in ((13, 27, 14, 6), (81, 21, 19, 6), (56, 66, 22, 5)):
    for i in range(count):
        lid = lid.cut(box(center, y0 + 3.15*i, 16, length, 1.65, 4, .78))

# Eight raised facets inside a recessed gem. The channels accept a contrasting paint fill.
facets = [
    [(-10,-2),(-5.6,-6.8),(-3.6,-2)], [(-5.6,-6.8),(0,-6.8),(-3.6,-2)],
    [(-3.6,-2),(0,-6.8),(3.6,-2)], [(0,-6.8),(5.6,-6.8),(3.6,-2)],
    [(5.6,-6.8),(10,-2),(3.6,-2)], [(-10,-2),(-3.6,-2),(0,8)],
    [(-3.6,-2),(3.6,-2),(0,8)], [(3.6,-2),(10,-2),(0,8)]
]
art = []
for facet in facets:
    points = [(57+x,-38-y) for x,y in facet]
    sketch = cq.Workplane("XY",origin=(0,0,top-.55)).polyline(points).close()
    art.append(sketch.offset2D(-.30, kind="intersection").extrude(.55).val())

def text_shape(text, size, x, y):
    return cq.Workplane("XY", origin=(x, -y, top-.55)).text(
        text, size, .55, font="DejaVu Sans", kind="bold", combine=False).val()

art.append(text_shape("QUANTZ", 5.3, 57, 52))
art.append(text_shape("M1", 3.6, 57, 58))
# Store the paint masks separately so the face prints flat.
for piece in art:
    lid = lid.cut(piece)
for part in (lid, tray):
    assert part.isValid() and len(part.Solids()) == 1
assert not lid.intersect(tray).Solids()
for name, shape in (("lid", lid), ("tray", tray)):
    print(name, round(shape.Volume(), 2), "mm3", flush=True)
    cq.exporters.export(shape, str(out / (name + ".stl")), tolerance=.025, angularTolerance=.12)
    cq.exporters.export(shape, str(out / (name + ".step")))
paint = cq.Compound.makeCompound(art)
cq.exporters.export(paint, str(out / "logo-fill.stl"), tolerance=.015)
case = cq.Assembly(name="Quantz_M1_case")
case.add(lid, name="Lid", color=cq.Color(.13,.18,.23))
case.add(tray, name="Tray", color=cq.Color(.035,.055,.08))
case.add(paint, name="Logo", color=cq.Color(.09,.85,.72))
case.save(str(out / "case.step"))
