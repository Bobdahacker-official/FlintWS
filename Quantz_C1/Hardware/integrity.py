"""Check the manufactured layer order, signal transitions and trace dimensions."""

from collections import defaultdict
from pathlib import Path
import math
import csv
import re
import pcbnew as k

ORDER = ["F.Cu"] + [f"In{i}.Cu" for i in range(1, 15)] + ["B.Cu"]
SIGNAL = {2, 4, 6, 9, 11, 13}
PLANES = {
    1: "GND",
    3: "VIN",
    5: "GND",
    7: "5V",
    8: "3V3",
    10: "GND",
    12: "GND",
    14: "GND",
}
# Finished dimensions in micrometres. Dk is the nominal design value.
SPACING = [80] + [86] * 6 + [66] + [86] * 6 + [80]
FOIL = [35] + [18] * 14 + [35]
DK = 3.4
LOSS = 0.005
WIDTH = {85: 100, 90: 92, 100: 78}
GAP = 250


def check_stack(board, path):
    if board.GetCopperLayerCount() != len(ORDER):
        raise ValueError("Unexpected copper layer count")
    stack = Path(path).read_text().split("(stackup", 1)[1].split("(copper_finish", 1)[0]
    layers = re.split(r'\(layer\s+"', stack)[1:]
    pos = {}
    z = 0
    nd = 0
    for block in layers:
        name = block.split('"', 1)[0]

        def value(key):
            m = re.search(r"\(" + key + r"\s+([\d.]+)\)", block)
            return float(m[1]) if m else None

        t = value("thickness")
        if name.endswith(".Cu"):
            i = len(pos)
            if ORDER[i] != name or t != FOIL[i] / 1000 or nd != i:
                raise ValueError(f"Wrong order or foil on {name}")
            pos[name] = z + t / 2
        elif name.startswith("dielectric "):
            if (
                t != SPACING[nd] / 1000
                or value("epsilon_r") != DK
                or value("loss_tangent") != LOSS
            ):
                raise ValueError(f"Unexpected dielectric specification at {name}")
            nd += 1
        z += t or 0
    if len(pos) != 16 or nd != 15 or not math.isclose(z, 1.60):
        raise ValueError("Stack does not sum to 1.60 mm")
    for i, net in PLANES.items():
        if not any(
            board.GetLayerName(zone.GetLayer()) == ORDER[i]
            and zone.GetNetname() == net
            and zone.IsFilled()
            for zone in board.Zones()
        ):
            raise ValueError(f"Missing filled {net} plane on {ORDER[i]}")
    with open("Stackup.csv", "w") as stream:
        out = csv.writer(stream, lineterminator="\n")
        out.writerow(
            [
                "Layer",
                "Assignment",
                "Foil um",
                "Centre depth mm",
                "Next dielectric um",
                "Dk",
                "Loss tangent",
            ]
        )
        for i, name in enumerate(ORDER):
            out.writerow(
                [
                    name,
                    PLANES.get(i, "Signal"),
                    FOIL[i],
                    f"{pos[name]:.4f}",
                    *([SPACING[i], DK, LOSS] if i < 15 else ["", "", ""]),
                ]
            )
    return pos


def impedance(net):
    if net.startswith(("N", "W_TX", "W_RX")):
        return 85
    if net.startswith(
        ("M0", "M1", "M2", "M3", "H0", "H1", "W_REF", "CLK", "SSDCLK", "REF")
    ):
        return 100
    return 90


def xy(pt):
    return pt.x, pt.y


def pair_report(board, path):
    depth = check_stack(board, path)
    lengths = defaultdict(lambda: defaultdict(float))
    endpoints = defaultdict(set)
    vias = defaultdict(list)
    ground = []
    pads = defaultdict(list)
    for foot in board.GetFootprints():
        for pad in foot.Pads():
            n = pad.GetNetname()
            pads[n].append(pad)
            if n == "GND" and pad.GetAttribute() == k.PAD_ATTRIB_PTH:
                ground.append(xy(pad.GetPosition()))
    nets = {n for n in pads if n.endswith(("_P", "_DP")) and n != "IS_P"}
    pairs = [(p, p[:-1] + ("M" if p.endswith("_DP") else "N")) for p in sorted(nets)]
    if len(pairs) != 45:
        raise ValueError(f"Expected 45 pairs, found {len(pairs)}")
    legs = {n for row in pairs for n in row}
    for item in board.GetTracks():
        n = item.GetNetname()
        if isinstance(item, k.PCB_VIA):
            v = xy(item.GetPosition())
            if n == "GND":
                ground.append(v)
            elif n in legs:
                vias[n].append(v)
        elif n in legs:
            layer = board.GetLayerName(item.GetLayer())
            if ORDER.index(layer) in SIGNAL and item.GetWidth() != k.FromMM(
                WIDTH[impedance(n)] / 1000
            ):
                raise ValueError(f"{n} on {layer} has wrong width")
            lengths[n][layer] += k.ToMM(item.GetLength())
            for pt in (item.GetStart(), item.GetEnd()):
                endpoints[n, xy(pt)].add(layer)

    def measure(n):
        if not lengths[n]:
            raise ValueError(f"No copper found for {n}")
        spans = []
        distances = []
        for v in vias[n]:
            contact = set(endpoints[n, v])
            for pad in pads[n]:
                if pad.HitTest(k.VECTOR2I(*v)):
                    contact.update(
                        board.GetLayerName(face)
                        for face in (k.F_Cu, k.B_Cu)
                        if pad.IsOnLayer(face)
                    )
            if len(contact) < 2:
                raise ValueError(f"Via on {n} does not join two layers at {v}")
            zs = [depth[layer] for layer in contact]
            spans.append(round(max(zs) - min(zs), 5))
            distances.append(min(math.dist(v, g) for g in ground) / 1e6)
        return sum(lengths[n].values()), sorted(spans), max(distances, default=0)

    with open("Pairs.csv", "w") as stream:
        w = csv.writer(stream, lineterminator="\n")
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
                "Main layer",
                "P via span mm",
                "N via span mm",
                "P total mm",
                "N total mm",
                "Total difference mm",
                "Farthest return mm",
                "Main width um",
                "Differential ohms",
            ]
        )
        for p, n in pairs:
            a, sp, ra = measure(p)
            b, sn, rb = measure(n)
            main = [max(lengths[m], key=lengths[m].get) for m in (p, n)]
            if main[0] != main[1] or sp != sn or len(sp) > 2:
                raise ValueError(f"{p}/{n} layer transition mismatch {main} {sp} {sn}")
            if abs(a - b) > 0.05:
                raise ValueError(f"{p}/{n} exceeds 50 um intra-pair skew")
            if not p.startswith("REF") and ORDER.index(main[0]) not in SIGNAL:
                raise ValueError(f"Missing stripline run on {p}")
            u, v = a + sum(sp), b + sum(sn)
            w.writerow(
                [
                    p,
                    n,
                    *[f"{x:.3f}" for x in (a, b, abs(a - b))],
                    len(sp),
                    len(sn),
                    *[" ".join(sorted(lengths[m])) for m in (p, n)],
                    main[0],
                    *[
                        f"{x:.4f}"
                        for x in (sum(sp), sum(sn), u, v, abs(u - v), max(ra, rb))
                    ],
                    WIDTH[impedance(p)] if sp else 100,
                    impedance(p) if sp else "Source termination",
                ]
            )


def configure_classes(pro, nets):
    """Set interactive pair width and edge gap by interface in the KiCad project."""
    settings = pro["net_settings"]
    default = next(c for c in settings["classes"] if c["name"] == "Default")
    groups = {z: f"C1 {z} ohm" for z in WIDTH}
    settings["classes"] = [
        c for c in settings["classes"] if c["name"] not in groups.values()
    ]
    patterns = [
        p for p in settings["netclass_patterns"] if p["netclass"] not in groups.values()
    ]
    for priority, (z, width) in enumerate(WIDTH.items()):
        settings["classes"].append(
            dict(
                default,
                name=groups[z],
                priority=priority,
                track_width=width / 1000,
                diff_pair_width=width / 1000,
                diff_pair_gap=(GAP - width) / 1000,
            )
        )
    for p in sorted(nets):
        if not p.endswith(("_P", "_DP")) or p == "IS_P" or p.startswith("REF"):
            continue
        for n in (p, p[:-1] + ("M" if p.endswith("_DP") else "N")):
            if n not in nets:
                raise ValueError(f"{p} missing partner {n}")
            patterns.append({"netclass": groups[impedance(n)], "pattern": n})
    settings["netclass_patterns"] = patterns
