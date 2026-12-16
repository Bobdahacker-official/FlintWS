"""Readable board map drawn from the CAD coordinates."""

from layout import parts, mounts, buttons
from pathlib import Path

svg = [
    '<svg width="1280" height="750" viewBox="0 0 1280 750" xmlns="http://www.w3.org/2000/svg"><style>text{font-family:DejaVu Sans,sans-serif;fill:#eef8f5} .accent{fill:#64dfc1}.num{font-family:DejaVu Sans Mono,monospace;fill:#9ac3bd}</style>'
]


def rect(x, y, w, h, fill, r=5, edge="none"):
    svg.append(
        f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" stroke="{edge}" rx="{r}"/>'
    )


def text(x, y, s, size=14, cl="", a="middle"):
    svg.append(
        f'<text x="{x}" y="{y}" class="{cl}" font-size="{size}" text-anchor="{a}">{s}</text>'
    )


def hole(x, y, r, c):
    svg.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>')


rect(0, 0, 1280, 750, "#10191d", 0)
text(45, 57, "QUANTZ    /    C1", 31, "", "start")
text(
    1235, 55, "REV A     •     114 × 96 mm     /     CARRIER PLAN", 16, "accent", "end"
)
for side in (0, 1):
    base = 45 + 620 * side
    text(base, 110, ["01    Component side", "02    Underside"][side], 20, "", "start")

    def X(x):
        return base + 5 * (114 - x if side else x)

    def Y(y):
        return 645 - 5 * y

    rect(base, Y(96), 570, 480, "#193137", 15, "#4f7571")
    for x, y in mounts:
        hole(X(x), Y(y), 11, "#d6ae62")
        hole(X(x), Y(y), 8, "#10191d")
    for ref, name, x, y, z, w, d, h in parts:
        if (z < 0) != bool(side):
            continue
        cx, cy = X(x), Y(y)
        edge = "#799095"
        color = "#273f48"
        if ref in ["M1", "J10", "J11", "U1"]:
            edge = "#56bfaa"
            color = "#175244"
        rect(cx - w * 2.5, cy - d * 2.5, w * 5, d * 5, color, 5, edge)
        if ref == "J9":
            for i in range(20):
                for j in range(2):
                    rect(cx - 8 + j * 12.7, cy - 123 + 12.7 * i, 5, 5, "#e5b965", 1)
        elif ref == "M1":
            text(cx, cy - 99, "CM3588   /   8 GB LPDDR4X", 16)
            for j in range(2):
                rect(cx - 115 + j * 150, cy - 48, 80, 10, "#3a8073", 1)
                rect(cx - 115 + j * 150, cy + 38, 80, 10, "#3a8073", 1)
            rect(cx - 60, cy - 60, 120, 120, "#10191d", 5, "#72dabc")
            text(cx, cy - 5, "RK3588", 20)
            text(cx, cy + 20, "4 + 4 cores", 13, "accent")
            text(cx, cy + 103, "65 × 55 mm", 14)
        else:
            text(cx, cy + 4, name, min(15, w * 7 / len(name)))
            if side:
                text(
                    cx,
                    cy + 27,
                    "PCIe 3.0 ×4   /   2280" if ref == "J10" else "M.2 E   /   2230",
                    12,
                    "accent",
                )
        if ref.startswith("J") and int(ref[1:]) <= 8:
            text(cx, 142 if y > 80 else 685, ref, 14, "num")
    if side:
        rect(X(104), Y(60), 490, 180, "none", 12, "#eac480")
        text(X(55), Y(19), "Removable SSD hatch", 16)
        text(X(55), Y(10), "USB &amp; microSD edge", 13, "num")
    else:
        for _, name, y, _ in buttons:
            text(base + 577, Y(y) + 3, name, 10, "accent", "start")
        text(X(106), Y(77), "GPIO", 11, "accent")
text(
    45,
    723,
    "Placement envelopes   /   Heatsink and fan omitted for clarity",
    14,
    "num",
    "start",
)
text(1235, 723, "Bottom view flipped left to right", 14, "num", "end")
Path(__file__).with_name("Plan.svg").write_text("".join(svg) + "</svg>\n")
