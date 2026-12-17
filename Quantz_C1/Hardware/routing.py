"""Connect planes first, then route the local networks and paired interfaces."""

import math, subprocess, collections, hashlib, sys
from pathlib import Path
import pcbnew as k


def run(board, records, nets, pos, scratch):
    groups = collections.defaultdict(list)
    keys = [""] + list(nets)
    jobs = []
    planes = {
        "GND": [k.In1_Cu, k.In5_Cu, k.In10_Cu, k.In12_Cu, k.In14_Cu],
        "VIN": [k.In3_Cu],
        "3V3": [k.In8_Cu],
        "5V": [k.In7_Cu],
    }
    for ref, p, n, x, y, w, h, drill, back in records:
        if n:
            groups[n].append((x, y, back, drill, ref, p, w, h))
    inp = [str(len(records))]
    for ref, p, n, x, y, w, h, drill, back in records:
        if not p and drill:
            w += 0.25
            h += 0.25
        inp.append(
            f"{keys.index(n) if n else -1} {-1 if drill else back} {x} {y} {w} {h}"
        )

    def task(n, a, b, kind, rank):
        size = (
            2
            if n in ("PD_IN", "VPRE", "PF_SOURCE", "VIN")
            else (
                1
                if n.startswith(("VB_", "SDV", "C_VBUS", "FLASH_", "MCU_3V3"))
                or n in planes
                else 0
            )
        )
        if kind in (1, 6) and min(a[6:]) < 0.4:
            size = 0
        la, lb = a[2], b[2]
        if a[3]:
            la = lb
        if b[3]:
            lb = la
        if kind == 0 and n in ("POWER_N", "SBU2", "GPIO3_A4"):
            rank = (1.5, rank[1], n, 0)
        jobs.append(
            (
                rank,
                f"{keys.index(n)} {size} {la} {a[0]} {a[1]} {lb} {b[0]} {b[1]} {kind}",
            )
        )

    # Protect short, straight escapes on both sides of each fine-pitch row.
    for n, pads in groups.items():
        for a in pads:
            x, y, back, drill, ref, p, w, h = a
            dx = dy = 0
            if ref.startswith("CN"):
                shift = (1 if int(p) % 2 else -1) * (
                    0.95 if ((int(p) - 1) // 2) % 2 else 1.85
                )
                task(n, a, (x, y + shift, *a[2:]), 8, (-2, 0, "", len(jobs)))
                dy = 1.21 if int(p) % 2 else -1.21
            elif ref in ["J6", "J7"] and not drill:
                dy = -1.3
            elif ref in ["J10", "J11"] and p != "SH":
                dx = 1.3 if int(p) % 2 else -1.3
            elif ref in ["U2", "U3", "U11"] and min(w, h) < 0.4:
                nx, ny = {"U2": (33, 29), "U3": (16, 82), "U11": (61, 13.5)}[ref]
                if w > h:
                    dx = 0.8 if x > nx else -0.8
                else:
                    dy = 0.8 if y > ny else -0.8
            if dx or dy:
                task(n, a, (x + dx, y + dy, *a[2:]), 4, (-1, 0, n, 0))
    for n, pads in groups.items():
        if n not in planes and len(pads) > 1:
            for a in pads:
                if a[3] or not any(
                    math.dist(a[:2], b[:2]) > 7
                    or (a[4] in ("U11", "J3", "U2") and math.dist(a[:2], b[:2]) > 2)
                    for b in pads
                ):
                    continue
                task(n, a, a, 6, (0.5, min(a[6:]), n, 0))
        if n in planes:
            for a in pads:
                if not a[3]:
                    task(
                        n,
                        a,
                        a,
                        (
                            5
                            if (a[4], a[5])
                            in [
                                ("U2", "37"),
                                ("U3", "25"),
                                ("U11", "15"),
                                ("BT1", "2"),
                                ("MH9", "1"),
                                ("MH10", "1"),
                            ]
                            else 1
                        ),
                        (0, min(a[6:]), n, 0),
                    )
            continue
        todo = pads[:]
        done = [todo.pop()]
        while todo:
            length, a, b = min(
                (math.dist(u[:2], v[:2]), u, v) for u in done for v in todo
            )
            todo.remove(b)
            done.append(b)
            pair = (
                n.endswith(("_P", "_N", "_DM", "_DP"))
                and n not in ("IS_P", "IS_N")
                and len(pads) == 2
                and (
                    n[:-1] + "P" in groups
                    and n[:-1] + "N" in groups
                    or n[:-1] + "P" in groups
                    and n[:-1] + "M" in groups
                )
            )
            if pair:
                if a[4] > b[4]:
                    a, b = b, a
                task(
                    n, a, b, 2 if n[-1] == "P" else 3, (2, 0, n[:-1], int(n[-1] != "P"))
                )
            else:
                task(n, a, b, 0, (1 if length < 12 else 3, length, n, 0))
    data = "\n".join(inp + [v for _, v in sorted(jobs)]) + "\n"
    (scratch / "jobs").write_text(data)
    # The saved routing includes the hand-selected Rev A pair escapes.
    # Only replay against an exact match of pad geometry, net IDs and jobs.
    if "--reroute" in sys.argv:
        subprocess.run(
            ["g++", "-O3", "-std=c++17", "tracks.cpp", "-o", str(scratch / "tracks")],
            check=True,
        )
        ans = subprocess.check_output([str(scratch / "tracks")], input=data, text=True)
        (scratch / "paths").write_text(ans)
    else:
        if (
            hashlib.sha256(data.encode()).hexdigest()
            != "f081e68ff7581a3eefe2b38318278b6598cd43c26389bf5eb3a35ef35430333d"
        ):
            raise ValueError(
                "Pad map changed. Review .build/jobs before using --reroute."
            )
        ans = Path("C1.routes").read_text()
    # A same-layer route can make its initial fanout via redundant.
    ends = collections.defaultdict(set)
    for row in ans.splitlines():
        cols = row.split()
        if cols[0] == "T":
            for i in (4, 6):
                ends[cols[1], cols[i], cols[i + 1]].add(cols[3])
    # A plated, filled via can terminate off-centre within a rectangular land.
    # Check its actual copper contact rather than rounding the pad centre.
    lands = collections.defaultdict(list)
    for ref, p, n, x, y, w, h, drill, back in records:
        if n and not drill:
            lands[n].append((x, y, w / 2, h / 2, str(back)))
    for row in ans.splitlines():
        op, key, *args = row.split()
        n = keys[int(key)]
        if op == "F":
            raise ValueError(f"Open net {n} at {args}")
        if op == "V":
            if n not in planes:
                layers = ends[key, *args]
                vx, vy = (int(q) / 20 for q in args)
                for x, y, hw, hh, side in lands[n]:
                    if abs(vx - x) <= hw and abs(vy - y) <= hh:
                        layers.add(side)
                if len(layers) < 2:
                    continue
            v = k.PCB_VIA(board)
            v.SetPosition(pos(*(int(q) / 20 for q in args)))
            v.SetDrill(k.FromMM(0.2))
            v.SetWidth(k.F_Cu, k.FromMM(0.40))
            v.SetLayerPair(k.F_Cu, k.B_Cu)
        else:
            width, layer, *xy = args
            v = k.PCB_TRACK(board)
            v.SetLayer(
                [
                    k.F_Cu,
                    k.B_Cu,
                    k.In2_Cu,
                    k.In9_Cu,
                    k.In4_Cu,
                    k.In6_Cu,
                    k.In11_Cu,
                    k.In13_Cu,
                ][int(layer)]
            )
            v.SetWidth(k.FromMM(float(width)))
            x, y, X, Y = [int(q) / 20 for q in xy]
            v.SetStart(pos(x, y))
            v.SetEnd(pos(X, Y))
        v.SetNet(nets[n])
        board.Add(v)
    for n, layers in planes.items():
        for layer in layers:
            z = k.ZONE(board)
            z.SetLayer(layer)
            z.SetNet(nets[n])
            z.SetLocalClearance(k.FromMM(0.17))
            z.SetMinThickness(k.FromMM(0.15))
            z.SetPadConnection(k.ZONE_CONNECTION_FULL)
            outline = z.Outline()
            outline.NewOutline()
            z.SetIslandRemovalMode(k.ISLAND_REMOVAL_MODE_ALWAYS)
            for x, y in [
                (2, 0.6),
                (112, 0.6),
                (113.4, 2),
                (113.4, 94),
                (112, 95.4),
                (2, 95.4),
                (0.6, 94),
                (0.6, 2),
            ]:
                outline.Append(pos(x, y).x, pos(x, y).y)
            board.Add(z)

    # Parallel the load paths with surface copper. Leave R14's sense taps
    # separate from both current terminals all the way to the monitor.
    for layer, n, x1, y1, x2, y2 in [
        (k.F_Cu, "PD_IN", 2, 84.85, 20, 90.6),
        (k.F_Cu, "PF_SOURCE", 2, 75.8, 8.3, 82.6),
        (k.F_Cu, "VPRE", 2, 70, 13.5, 74.7),
        (k.F_Cu, "VIN", 16.5, 69.8, 20, 73.4),
        (k.B_Cu, "VIN", 13, 53.2, 18.6, 59.5),
        (k.B_Cu, "5V", 21.8, 53.2, 29, 63.8),
        (k.B_Cu, "VIN", 96, 65, 101, 72),
        (k.B_Cu, "3V3", 89, 60.9, 93.4, 74.6),
    ]:
        z = k.ZONE(board)
        z.SetLayer(layer)
        z.SetNet(nets[n])
        z.SetLocalClearance(k.FromMM(0.22))
        z.SetMinThickness(k.FromMM(0.25))
        z.SetPadConnection(k.ZONE_CONNECTION_FULL)
        z.SetIslandRemovalMode(k.ISLAND_REMOVAL_MODE_ALWAYS)
        outline = z.Outline()
        outline.NewOutline()
        for x, y in [(x1, y1), (x2, y1), (x2, y2), (x1, y2)]:
            point = pos(x, y)
            outline.Append(point.x, point.y)
        board.Add(z)
