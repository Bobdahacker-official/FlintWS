"""Export the carrier with KiCad 9. Run using /usr/bin/python3 release.py."""

from pathlib import Path
from tempfile import TemporaryDirectory
from collections import Counter
from html import escape
from zipfile import ZipFile, ZIP_DEFLATED
import csv
import hashlib
import os
import subprocess
import xml.etree.ElementTree as ET
import pcbnew as k
from integrity import pair_report, ORDER
from impedance import model

root = Path(__file__).resolve().parent
os.chdir(root)
pcb = "C1.kicad_pcb"
sch = "C1.kicad_sch"


def cli(*args):
    subprocess.run(["kicad-cli", *args], check=True)


def rows(path):
    with open(path) as f:
        return list(csv.DictReader(f))


def compare(netlist, board):
    """Check even no-connects, stacked pins and unnumbered mechanical holes."""
    review = rows("PinReview.csv")
    expected = {(r["Reference"], r["Pin"]): r["Net"] for r in review}
    assert len(review) == len(expected)
    assert all(bool(r["Net"]) != bool(r["Reason for open contact"]) for r in review)
    seen = {}
    for net in ET.parse(netlist).findall("./nets/net"):
        name = net.get("name")
        nodes = net.findall("node")
        if name.startswith("unconnected-"):
            assert len(nodes) == 1
            name = ""
        for node in nodes:
            key = node.get("ref"), node.get("pin")
            assert key not in seen, key
            seen[key] = name
    actual = {}
    for fp in board.GetFootprints():
        for pad in fp.Pads():
            key = fp.GetReference(), pad.GetNumber()
            name = pad.GetNetname()
            if not key[1]:
                assert not name, key
                if pad.IsOnLayer(k.F_Cu) or pad.IsOnLayer(k.B_Cu):
                    assert pad.GetAttribute() == k.PAD_ATTRIB_NPTH, key
                continue
            if name.startswith("unconnected-"):
                name = ""
            assert name == expected[key], (key, name, expected[key])
            actual[key] = name
    for source in [seen, actual]:
        if source != expected:
            raise ValueError(sorted(source.items() ^ expected.items()))
    nets = rows("Netlist.csv")
    assert {r["Net"]: int(r["Count"]) for r in nets} == Counter(
        filter(None, seen.values())
    )
    print(
        len(expected),
        "pins,",
        len(nets),
        "nets,",
        list(actual.values()).count(""),
        "intentional opens",
    )


def drawing(board, back, path):
    # Component-side view, pin 1 or A1 in orange. Footprint extents from courtyards.
    def local(point):
        x = k.ToMM(point.x) - 80
        return (114 - x if back else x), k.ToMM(point.y) - 54

    side = "BOTTOM" if back else "TOP"
    out = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="342mm" height="324mm" viewBox="-4 -8 122 115">',
        '<rect x="-4" y="-8" width="122" height="115" fill="white"/>',
        '<rect width="114" height="96" rx="3" fill="#112638"/>',
        f'<text x="0" y="-3" font-family="sans-serif" font-weight="bold" font-size="2.6" fill="#142939">QUANTZ C1   /   {side}   /   COMPONENT VIEW</text>',
        '<text x="0" y="101" font-family="sans-serif" font-size="1.8" fill="#142939">Orange marks pin 1 or A1. Front USB edge faces down. Dimensions in mm.</text>',
    ]
    for fp in board.GetFootprints():
        ref = fp.GetReference()
        mount = ref.startswith("MH") and int(ref[2:]) <= 8
        if not mount and fp.IsFlipped() != back:
            continue
        court = [
            g.GetBoundingBox()
            for g in fp.GraphicalItems()
            if g.GetLayer() in (k.F_CrtYd, k.B_CrtYd)
        ]
        box = court[0] if court else fp.GetBoundingBox(False)
        for item in court[1:]:
            box.Merge(item)
        x, y = local(box.GetCenter())
        w, h = k.ToMM(box.GetWidth()), k.ToMM(box.GetHeight())
        size = min(h * 0.55, w / (len(ref) * 0.8), 1.48)
        out.append(
            f'<g><title>{ref} {escape(fp.GetValue())}</title><rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx=".18" fill="#225666" stroke="#9edcd5" stroke-width=".07"/>'
        )
        for pad in fp.Pads():
            if pad.GetNumber() in ("1", "A1") and ref.startswith(
                ("CN", "J", "U", "Q", "D", "Y", "BT", "R14")
            ):
                px, py = local(pad.GetPosition())
                out.append(f'<circle cx="{px}" cy="{py}" r=".23" fill="#ffa33c"/>')
        out.append(
            f'<text x="{x}" y="{y+size*.355}" text-anchor="middle" font-family="sans-serif" font-size="{size}" fill="white">{ref}</text></g>'
        )
    path.write_text("\n".join(out + ["</svg>"]))


def bundle(name, files):
    with ZipFile(name + ".zip", "w", ZIP_DEFLATED, compresslevel=8) as archive:
        lines = []
        for title, source in sorted(files.items()):
            content = source.read_bytes()
            if not content:
                raise ValueError(source)
            archive.writestr(title, content)
            lines.append(hashlib.sha256(content).hexdigest() + "  " + title)
        archive.writestr("SHA256SUMS", "\n".join(lines) + "\n")


def release(tmp):
    fab, assembly = tmp / "fab", tmp / "assembly"
    fab.mkdir()
    assembly.mkdir()
    board = k.LoadBoard(pcb)
    cli("sch", "erc", "--exit-code-violations", "-o", tmp / "ERC.txt", sch)
    cli(
        "pcb",
        "drc",
        "--exit-code-violations",
        "--schematic-parity",
        "-o",
        tmp / "DRC.txt",
        pcb,
    )
    cli("sch", "export", "netlist", "--format", "kicadxml", "-o", tmp / "nets.xml", sch)
    compare(tmp / "nets.xml", board)
    pair_report(board, pcb)
    model()
    cli("sch", "export", "pdf", "-o", "C1.pdf", sch)
    layers = ORDER + ["F.Mask", "B.Mask", "F.Silkscreen", "B.Silkscreen", "Edge.Cuts"]
    for folder, plots in [(fab, layers), (assembly, ["F.Paste", "B.Paste"])]:
        cli(
            "pcb",
            "export",
            "gerbers",
            "--no-protel-ext",
            "--layers",
            ",".join(plots),
            "-o",
            str(folder) + "/",
            pcb,
        )
        assert len(list(folder.glob("*.gbr"))) == len(plots)
    cli(
        "pcb",
        "export",
        "drill",
        "--excellon-separate-th",
        "--excellon-oval-format",
        "route",
        "-o",
        str(fab) + "/",
        pcb,
    )
    assert len(list(fab.glob("*.drl"))) == 2
    cli("pcb", "export", "ipcd356", "-o", fab / "C1.d356", pcb)
    pos = ["pcb", "export", "pos", "--format", "csv", "--units", "mm", "--side", "both"]
    cli(*pos, "--smd-only", "-o", "C1-position.csv", pcb)
    cli(*pos, "-o", assembly / "All-positions.csv", pcb)
    full = {r["Ref"]: r for r in rows(assembly / "All-positions.csv")}
    smd = {r["Ref"] for r in rows("C1-position.csv")}
    assert smd <= full.keys()
    bom = rows("BOM.csv")
    assert {r["Reference"] for r in bom} == {
        fp.GetReference() for fp in board.GetFootprints()
    }
    with (assembly / "Fit-list.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(
            ["Reference", "Part or value", "Side", "Placement", "Footprint"]
        )
        for r in bom:
            ref = r["Reference"]
            if ref.startswith("TP") or (ref.startswith("MH") and int(ref[2:]) <= 8):
                assert ref not in full
                continue
            p = full.pop(ref)
            assert p["Val"] == r["Part or value"] and p["Side"] == (
                "top" if r["Side"] == "F" else "bottom"
            )
            assert abs(float(p["PosX"]) - 80 - float(r["X mm"])) < 0.001
            assert abs(float(p["PosY"]) + 150 - float(r["Y mm"])) < 0.001
            writer.writerow(
                [
                    ref,
                    p["Val"],
                    p["Side"],
                    "SMT" if ref in smd else "Through-hole or mixed",
                    p["Package"],
                ]
            )
    assert not full
    for side in ["Top", "Bottom"]:
        drawing(board, side == "Bottom", assembly / (side + ".svg"))
    data = {p.name: p for p in root.glob("*.csv")}
    data.update({n: root / n for n in ("C1.pdf", "Manufacturing.md")})
    bundle(
        "C1-Fabrication",
        {p.name: p for p in fab.iterdir()}
        | {
            "Manufacturing.md": root / "Manufacturing.md",
            "Pairs.csv": root / "Pairs.csv",
            "Impedance.csv": root / "Impedance.csv",
            "Stackup.csv": root / "Stackup.csv",
        },
    )
    bundle(
        "C1-Assembly",
        {p.name: p for p in assembly.iterdir() if p.suffix != ".gbrjob"} | data,
    )
    project = {
        str(p.relative_to(root)): p
        for pattern in [
            "C1.kicad_*",
            "C1.routes",
            "*.json",
            "*.py",
            "tracks.cpp",
            "*-lib-table",
            "Quantz.pretty/*.kicad_mod",
            "README.md",
        ]
        for p in root.glob(pattern)
        if p.suffix != ".kicad_prl"
    }
    bundle(
        "Quantz-C1-KiCad", project | data | {s: tmp / s for s in ["ERC.txt", "DRC.txt"]}
    )


if __name__ == "__main__":
    with TemporaryDirectory() as folder:
        release(Path(folder))
