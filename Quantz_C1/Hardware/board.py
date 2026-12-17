"""Build the sixteen-layer C1 PCB using the KiCad 9 Python bindings."""

from pathlib import Path
import os, csv, json, math, sys, subprocess
import pcbnew as k

# Resolve the current module map before importing the circuit.
subprocess.run(
    [sys.executable, str(Path(__file__).with_name("interfaces.py"))], check=True
)
from carrier import parts, root
from layout import W, D
from integrity import configure_classes, FOIL, SPACING, DK, LOSS, ORDER

os.chdir(root)
scratch = root.parent / ".build"
scratch.mkdir(exist_ok=True)
lib = root / "Quantz.pretty"
lib.mkdir(exist_ok=True)
board = k.BOARD()
board.SetCopperLayerCount(len(ORDER))
board.GetTitleBlock().SetTitle("Quantz C1 Carrier")
board.GetTitleBlock().SetRevision("A2")
nets = {}


def net(name):
    if name not in nets:
        nets[name] = k.NETINFO_ITEM(board, name)
        board.Add(nets[name])
    return nets[name]


mm = k.FromMM


def pos(x, y):
    return k.VECTOR2I_MM(80 + x, 150 - y)


def text(x, y, s, size=0.86, back=False, angle=0):
    t = k.PCB_TEXT(board)
    t.SetText(s)
    t.SetTextSize(k.VECTOR2I_MM(size, size))
    t.SetTextThickness(mm(max(0.13, size * 0.16)))
    t.SetLayer(k.B_SilkS if back else k.F_SilkS)
    t.SetMirrored(back)
    t.SetTextAngle(k.EDA_ANGLE(angle, k.DEGREES_T))
    t.SetPosition(pos(x, y))
    board.Add(t)


def edge(a, b, c=None):
    s = k.PCB_SHAPE(board)
    s.SetWidth(mm(0.05))
    s.SetLayer(k.Edge_Cuts)
    if c:
        s.SetShape(k.SHAPE_T_ARC)
        s.SetArcGeometry(pos(*a), pos(*c), pos(*b))
    else:
        s.SetShape(k.SHAPE_T_SEGMENT)
        s.SetStart(pos(*a))
        s.SetEnd(pos(*b))
    board.Add(s)


r = 3
v = r - r / math.sqrt(2)
for x, y, s, t in [(0, 0, 1, 1), (W, 0, -1, 1), (W, D, -1, -1), (0, D, 1, -1)]:
    edge((x + s * r, y), (x, y + t * r), (x + s * v, y + t * v))
for x in [0, W]:
    edge((x, r), (x, D - r))
for y in [0, D]:
    edge((r, y), (W - r, y))


# Global optical alignment on both faces, 1 mm copper, 2 mm mask, no paste.
for x, y in [(3, 11.5), (111, 11.5), (111, 84.5)]:
    for layer, radius in [(k.F_Cu, 0.5), (k.B_Cu, 0.5), (k.F_Mask, 1), (k.B_Mask, 1)]:
        mark = k.PCB_SHAPE(board)
        mark.SetLayer(layer)
        mark.SetShape(k.SHAPE_T_CIRCLE)
        mark.SetCenter(pos(x, y))
        mark.SetEnd(pos(x + radius, y))
        mark.SetWidth(0)
        mark.SetFilled(True)
        board.Add(mark)


def custom(name):
    f = k.FOOTPRINT(board)
    f.SetFPID(k.LIB_ID("Quantz", name))
    f.SetReference("REF**")
    f.SetValue(name)
    f.SetAttributes(k.FP_THROUGH_HOLE if name.startswith("LPJ") else k.FP_SMD)

    def pad(num, x, y, w, h, drill=None):
        p = k.PAD(f)
        p.SetNumber(str(num))
        p.SetPosition(k.VECTOR2I_MM(x, -y))
        p.SetSize(k.VECTOR2I_MM(w, h))
        p.SetShape(k.PAD_SHAPE_CIRCLE if drill else k.PAD_SHAPE_RECT)
        if drill:
            p.SetDrillSize(k.VECTOR2I_MM(drill, drill))
            p.SetAttribute(k.PAD_ATTRIB_PTH if num else k.PAD_ATTRIB_NPTH)
            p.SetLayerSet(k.PAD.PTHMask() if num else k.PAD.UnplatedHoleMask())
        else:
            p.SetAttribute(k.PAD_ATTRIB_SMD)
            p.SetLayerSet(k.PAD.SMDMask())
        f.Add(p)

    if name == "DF40HC_100DS":
        for n in range(100):
            pad(
                n + 1,
                -9.8 + 0.4 * (n // 2),
                (-1 if n % 2 else 1) * 1.355,
                0.2032,
                1.143,
            )
        a, b = 11.3, 1.445
    elif name == "XIAO_RP2040":
        for i in range(7):
            pad(i + 1, -7.62, 7.62 - 2.54 * i, 2.95, 1.5)
            pad(14 - i, 7.62, 7.62 - 2.54 * i, 2.95, 1.5)
        a, b = 8.9, 10.5
    elif name == "LPJM4938GENL":
        for i in range(10):
            pad(i + 1, -5.715 + i * 1.27, -6.35 - 2.54 * (i % 2), 1.4224, 1.4224, 0.9)
        for i, x in enumerate([-6.6294, -4.0894, 4.0894, 6.6294]):
            pad(i + 11, x, 4.064, 1.397, 1.397, 0.9)
        for s in (-1, 1):
            pad("", 5.715 * s, 0, 3.2, 3.2, 3.2)
            pad(15, s * 7.874, -3.048, 2.15, 2.15, 1.57)
        a, b = 8.4, 10.5
    elif name == "M2_Boss":
        pad(1, 0, 0, 5.5, 5.5)
        next(iter(f.Pads())).SetShape(k.PAD_SHAPE_CIRCLE)
        a, b = 2.75, 2.75
    elif name.startswith("M2_Key_"):
        skip = range(59, 67) if name.endswith("M") else range(24, 32)
        for i in range(1, 76):
            if i not in skip:
                pad(i, 3.775 if i % 2 else -3.775, 9.5 - 0.25 * i, 1.5494, 0.3048)
        for s in (-1, 1):
            pad("SH", 3, s * 10.35, 2.7432, 1.1938)
        pad("", -1.5, -10, 1.6, 1.6, 1.6)
        # TE 2199230 sheet 3. Pin 1 end has the smaller locating peg.
        pad("", -1.5, 10, 1.1, 1.1, 1.1)
        a, b = 4.6, 11
    else:
        raise KeyError(name)
    for side in [k.F_Fab, k.F_CrtYd]:
        padspace = 0.25 if side == k.F_CrtYd else 0
        w, h = a + padspace, b + padspace
        if side == k.F_CrtYd and name.startswith("DF"):
            h = 2.15
        if side == k.F_CrtYd and name.startswith("LPJ"):
            w = 9.15
        shape = k.PCB_SHAPE(f)
        shape.SetShape(k.SHAPE_T_RECT)
        shape.SetLayer(side)
        shape.SetWidth(mm(0.05))
        shape.SetStart(k.VECTOR2I_MM(-w, -h))
        shape.SetEnd(k.VECTOR2I_MM(w, h))
        f.Add(shape)
    f.Reference().SetVisible(False)
    f.Value().SetVisible(False)
    k.PCB_IO_KICAD_SEXPR().FootprintSave(str(lib), f)
    return f


Path("fp-lib-table").write_text(
    '(fp_lib_table (version 7) (lib (name "Quantz")(type "KiCad")(uri "${KIPRJMOD}/Quantz.pretty")(options "")(descr "C1 module and socket footprints")))\n'
)
records = []
loaded = {}
placement = (
    json.loads(Path("placement.json").read_text())
    if Path("placement.json").exists()
    else {}
)
boxes = {}

for ref, (value, fp, x, y, pinout, angle, back) in parts.items():
    x, y = placement.get(ref, (x, y))
    group, name = fp.split(":")
    if ref == "J2":
        f = k.PCB_IO_KICAD_SEXPR().FootprintLoad(
            "/usr/share/kicad/footprints/Connector_USB.pretty",
            "USB_A_Wuerth_61400826021_Horizontal_Stacked",
        )
    elif group == "Quantz":
        f = custom(name)
    else:
        if fp not in loaded:
            loaded[fp] = k.PCB_IO_KICAD_SEXPR().FootprintLoad(
                "/usr/share/kicad/footprints/" + group + ".pretty", name
            )
        f = loaded[fp].Duplicate()
        assert f, fp
    if ref == "J2":
        for item in list(f.GraphicalItems()):
            if item.GetLayer() == k.F_SilkS:
                f.Remove(item)
    f.SetFPID(k.LIB_ID(group, name))
    if ref == "J2":
        k.PCB_IO_KICAD_SEXPR().FootprintSave(str(lib), f)
    f.SetReference(ref)
    f.SetValue(value)
    import uuid

    path = k.KIID_PATH()
    for tag in ["page", ref]:
        path.push_back(
            k.KIID(str(uuid.uuid5(uuid.NAMESPACE_URL, "quantz-c1/pcb/" + tag)))
        )
    f.SetPath(path)
    f.SetPosition(pos(x, y))
    f.Reference().SetVisible(False)
    f.Value().SetVisible(False)
    f.SetOrientationDegrees(angle)
    board.Add(f)
    if back:
        f.Flip(pos(x, y), k.FLIP_DIRECTION_TOP_BOTTOM)
    court = [
        o.GetBoundingBox()
        for o in f.GraphicalItems()
        if o.GetLayer() in (k.F_CrtYd, k.B_CrtYd)
    ]
    if court:
        box = court[0]
        for g in court[1:]:
            box.Merge(g)
    else:
        box = f.GetBoundingBox(False)
    boxes[ref] = [
        x,
        y,
        k.ToMM(box.GetLeft()) - 80,
        150 - k.ToMM(box.GetBottom()),
        k.ToMM(box.GetRight()) - 80,
        150 - k.ToMM(box.GetTop()),
        int(back),
    ]
    numbers = set()
    for p in f.Pads():
        if not p.IsOnLayer(k.F_Cu) and not p.IsOnLayer(k.B_Cu):
            continue
        number = p.GetNumber()
        if number:
            numbers.add(number)
            if pinout[number]:
                p.SetNet(net(pinout[number]))
        box = p.GetBoundingBox()
        t = p.GetPosition()
        records.append(
            [
                ref,
                number,
                p.GetNetname(),
                round(k.ToMM(t.x) - 80, 5),
                round(150 - k.ToMM(t.y), 5),
                k.ToMM(box.GetWidth()),
                k.ToMM(box.GetHeight()),
                int(bool(p.GetDrillSize().x)),
                int(back),
            ]
        )
    assert set(pinout) == numbers, (ref, set(pinout) ^ numbers)
(scratch / "boxes.json").write_text(json.dumps(boxes))
# Permanent assembly callouts and orientation marks.
text(46, 54, "QUANTZ   C1", 2.3)
text(46, 49, "REV A2  /   RK3588", 1.2)
for x, y, n in [
    (44.2254, 22.355, 1),
    (44.2254, 71.645, 2),
    (68.3254, 22.355, 3),
    (68.3254, 71.645, 4),
]:
    text(x, y, "CN" + str(n))
    text(x - 10, y + 2.85, "1")
for x, y, s in [
    (6, 13, "USB 3"),
    (29.5, 9, "USB 2"),
    (71, 6, "DATA"),
    (74, 11, "SD"),
    (24, 93, "PD IN"),
    (50, 91, "HDMI 0"),
    (75, 91, "HDMI 1"),
    (100, 87, "2.5G"),
    (70, 19, "DBG"),
    (13, 29, "FAN"),
    (6, 29, "NTC"),
    (106, 76, "01  02"),
    (106, 20, "39  40"),
]:
    text(x, y, s)
for i, row in enumerate(csv.DictReader(open("gpio.csv"))):
    text(
        101 if not i % 2 else 110.9,
        72.13 - i // 2 * 2.54,
        row["signal"].replace("GPIO", "").replace("_", ""),
        0.8,
        not (i % 2 == 0 and 51 < 72.13 - i // 2 * 2.54 < 72),
    )
text(53, 39, "QUANTZ  C1    /    NVMe  2280", 1.5, True)
text(65, 63, "WLAN  2230", 1.1, True)
with (scratch / "pads.json").open("w") as f:
    json.dump(records, f)
with open("BOM.csv", "w") as stream:
    w = csv.writer(stream, lineterminator="\n")
    w.writerow(
        ["Reference", "Part or value", "Footprint", "Side", "X mm", "Y mm", "Rotation"]
    )
    for ref, (val, fp, x, y, pins, angle, back) in parts.items():
        w.writerow(
            [
                ref,
                val,
                fp,
                "B" if back else "F",
                *[round(v, 5) for v in boxes[ref][:2]],
                angle,
            ]
        )
import routing

routing.run(board, records, nets, pos, scratch)
# Synchronize KiCad-generated NC identifiers, including pin functions.
import xml.etree.ElementTree as ET

subprocess.run(["python3", "schematic.py"], check=True)
subprocess.run(
    [
        "kicad-cli",
        "sch",
        "export",
        "netlist",
        "--format",
        "kicadxml",
        "-o",
        str(scratch / "c1.xml"),
        "C1.kicad_sch",
    ],
    check=True,
)
for n in ET.parse(scratch / "c1.xml").findall("./nets/net"):
    name = n.get("name")
    for node in n.findall("node"):
        f = board.FindFootprintByReference(node.get("ref"))
        for a in f.Pads():
            if a.GetNumber() != node.get("pin"):
                continue
            if name.startswith("unconnected-"):
                a.SetNet(net(name))
            else:
                assert a.GetNetname() == name, (
                    f.GetReference(),
                    a.GetNumber(),
                    a.GetNetname(),
                    name,
                )
            a.SetPinType(node.get("pintype", "passive"))
            a.SetPinFunction(node.get("pinfunction", ""))
k.SaveBoard("C1.kicad_pcb", board)

pro = json.loads(Path("C1.kicad_pro").read_text())
pro["board"]["design_settings"]["rules"].update(
    min_clearance=0.12,
    min_track_width=0.078,
    min_via_diameter=0.4,
    min_through_hole_diameter=0.2,
    min_hole_clearance=0.18,
    min_copper_edge_clearance=0.25,
)
pro["net_settings"]["classes"][0].update(
    clearance=0.12, track_width=0.13, via_diameter=0.4, via_drill=0.2
)
configure_classes(pro, nets)
pro["meta"]["filename"] = "C1.kicad_pro"
Path("C1.kicad_pro").write_text(json.dumps(pro, indent=2) + "\n")


# KiCad 9 does not expose BOARD_STACKUP setters through pcbnew's Python
# binding. Serialize the nominal construction before KiCad reloads and fills.
def add_stackup(path):
    def surface(face):
        return [
            f'(layer "{face}.SilkS" (type "{face}.SilkS") (color "White"))',
            f'(layer "{face}.Paste" (type "{face}.Paste"))',
            f'(layer "{face}.Mask" (type "{face}.Mask") (color "Green") (thickness 0.01))',
        ]

    layers = surface("F")
    for i, layer in enumerate(ORDER):
        if i:
            material = "prepreg" if i % 2 else "core"
            thickness = SPACING[i - 1] / 1000
            layers.append(
                f'(layer "dielectric {i}" (type "{material}") (thickness {thickness}) (material "Low-loss FR4") (epsilon_r {DK}) (loss_tangent {LOSS}))'
            )
        foil = FOIL[i] / 1000
        layers.append(f'(layer "{layer}" (type "copper") (thickness {foil}))')
    layers.extend(reversed(surface("B")))
    fields = "\n".join(layers)
    src = path.read_text()
    assert src.count("(setup\n") == 1 and "(stackup" not in src
    path.write_text(
        src.replace(
            "(setup\n",
            f'(setup\n(stackup\n{fields}\n(copper_finish "ENIG")(dielectric_constraints yes))\n',
        )
    )


add_stackup(Path("C1.kicad_pcb"))
b = k.LoadBoard("C1.kicad_pcb")
b.BuildConnectivity()
k.ZONE_FILLER(b).Fill(b.Zones())
k.SaveBoard("C1.kicad_pcb", b)
Path("C1.kicad_pro").write_text(json.dumps(pro, indent=2) + "\n")

subprocess.run([sys.executable, "export.py"], check=True)
