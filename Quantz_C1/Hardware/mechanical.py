"""Generate the C1 enclosure, heatsink, service hatch, and assembly envelopes."""

from pathlib import Path
import cadquery as cq
from layout import W, D, parts, ports, mounts, buttons

root = Path(__file__).resolve().parents[1]


def block(x, y, z, w, d, h, r=0):
    s = cq.Workplane("XY").box(w, d, h)
    if r:
        s = s.edges("|Z").fillet(r)
    return s.translate((x, y, z))


def disk(x, y, z, d, h):
    return cq.Workplane("XY").circle(d / 2).extrude(h).translate((x, y, z - h / 2))


def save(s, name):
    s.val().exportStep(str(root / (name + ".step")))
    assert s.val().isValid() and len(s.solids().vals()) == 1, name
    print(name, round(s.val().Volume()), flush=True)


# A split at PCB top lets connectors load into open saddles.
pcb = block(57, 48, -0.8, W, D, 1.6, 3)
tray = block(57, 48, -6, 120, 102, 12, 6).cut(block(57, 48, -4, 116, 98, 12, 4))
lid = block(57, 48, 16, 120, 102, 32, 6).cut(block(57, 48, 14, 116, 98, 32, 4))
for x, y in mounts:
    pcb = pcb.cut(disk(x, y, -1, 3.2, 4))
    tray = tray.union(disk(x, y, -5.8, 7, 8.4)).cut(disk(x, y, -6, 3.4, 16))
    lid = lid.union(disk(x, y, 15.1, 7, 30.2)).cut(disk(x, y, 5, 4.1, 12))
for ref, name, x, y, z, w, d, h in ports:
    cut = block(x, 0 if y < 20 else D, z, w + 1.8, 9, h + 1.6, 0.6)
    tray = tray.cut(cut)
    lid = lid.cut(cut)
for ref, name, y, width in buttons:
    lid = lid.cut(
        cq.Workplane("YZ")
        .center(y, 3.7)
        .circle(width / 2)
        .extrude(8)
        .translate((110, 0, 0))
    )
lid = lid.cut(block(106, 48, 31, 9, 55, 6, 1))
# Ventilation and fan bolt circle, isolated from antenna windows.
for x in (43, 75):
    for y in (31, 63):
        lid = lid.cut(disk(x, y, 31, 3.4, 6))
for i in range(-5, 6):
    length = 2 * (19**2 - (i * 3.3) ** 2) ** 0.5
    lid = lid.cut(block(59 + i * 3.3, 47, 31, 2.15, length, 6, 1))
for y in (0, D):
    for x in range(17, 100, 5):
        lid = lid.cut(block(x, y, 24, 2.3, 10, 7, 1))
logo = (
    cq.Workplane("XY")
    .text("QUANTZ", 5, 0.55, font="DejaVu Sans", kind="bold")
    .translate((19, 50, 31.55))
)
lid = lid.cut(logo).cut(
    cq.Workplane("XY")
    .text("C1", 5, 0.6, font="DejaVu Sans", kind="bold")
    .translate((19, 42, 31.55))
)
# Underside access. Captive lip on all four sides of the opening.
tray = tray.cut(block(55, 42, -11, 89, 28, 6, 2))
tray = tray.cut(block(55, 42, -11.6, 98, 36, 1.6, 3))
hatch = block(55, 42, -11.4, 97.4, 35.4, 1.2, 2.7)
for x in (8.6, 101.4):
    for y in (27, 57):
        tray = tray.union(disk(x, y, -9, 4, 3)).cut(disk(x, y, -10, 1.7, 7))
        hatch = hatch.cut(disk(x, y, -11, 2.4, 4))
for x in range(23, 91, 5):
    hatch = hatch.cut(block(x, 42, -11, 2.2, 18, 4, 1))
sink = block(59, 47, 10, 49, 44, 2, 2)
for i in range(16):
    sink = sink.union(block(36.5 + i * 3, 47, 15, 1.2, 42, 8.1, 0.35))
fan = block(59, 47, 24.5, 40, 40, 10, 3).cut(disk(59, 47, 24.5, 37.5, 12))
for x in (43, 75):
    for y in (31, 63):
        fan = fan.cut(disk(x, y, 24.5, 3.4, 12))
for s, n in [
    (lid, "Case/Lid"),
    (tray, "Case/Tray"),
    (hatch, "Case/Hatch"),
    (sink, "Case/Heatsink"),
    (pcb, "Hardware/Carrier"),
]:
    save(s, n)
a = cq.Assembly(name="Quantz-C1")


def add(part, label, color):
    a.add(part, name=label, color=cq.Color(color))


add(pcb, "PCB", "DARKSLATEGRAY")
for ref, name, x, y, z, w, d, h in parts:
    body = block(x, y, z, w, d, h, 0.45)
    if ref in [p[0] for p in ports]:
        body = body.cut(block(x, 0 if y < 20 else D, z, w - 1.2, 11, h - 1.1, 0.35))
        if name.startswith("USB"):
            body = body.union(block(x, 3, z, w - 0.5, 10, 1))
    add(body, ref, "GRAY75" if ref in [p[0] for p in ports] else "DARKGREEN")
add(block(59, 47, 7.8, 23, 23, 2.4), "SoC-envelope", "GRAY20")
for i in range(20):
    for j in range(2):
        add(
            block(104.73 + 2.54 * j, 23.87 + i * 2.54, 23, 0.63, 0.63, 26),
            f"Pin{2*i+j+1}",
            "GOLD",
        )
for ref, _, y, w in buttons:
    add(block(112.5, y, 2.6, 3, 5, 5.2), ref, "GRAY35")
a.export(str(root / "Hardware/Bare.step"))
for s, n, c in [
    (tray, "Tray", "GRAY15"),
    (hatch, "Hatch", "GRAY25"),
    (lid, "Lid", "DARKSLATEGRAY"),
    (sink, "Aluminium", "GRAY60"),
    (fan, "Fan", "GRAY20"),
]:
    add(s, n, c)
a.export(str(root / "Full/Quantz-C1.step"))
a.export(str(root / "Full/Quantz-C1.glb"))
