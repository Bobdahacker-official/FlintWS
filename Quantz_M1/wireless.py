"""Extend the frozen 65 mm core after routing. Keep its USB pairs and guards intact."""
import json
from pathlib import Path

import pcbnew as p
from pcbnew import FromMM as mm

from close import route, save
from rebrand import V

board = p.LoadBoard("quantz_m1.kicad_pcb")
parts = json.loads(Path("parts.json").read_text())
assert "A1" not in parts and board.FindFootprintByReference("JH1").GetPosition() == V(2.02, 22)
board.Move(V(34, 0))
for part in parts.values():
    part["x"] = round(part["x"] + 34, 5)

# Leave the battery connector accessible through the recessed edge.
outline = json.loads(Path("rev_e.json").read_text())["outline"]
for item in list(board.GetDrawings()):
    if item.GetLayer() == p.Edge_Cuts:
        board.Delete(item)
for a, b in zip(outline, outline[1:] + outline[:1]):
    edge = p.PCB_SHAPE(board)
    edge.SetLayer(p.Edge_Cuts)
    edge.SetShape(p.SHAPE_T_SEGMENT)
    edge.SetStart(V(*a))
    edge.SetEnd(V(*b))
    edge.SetWidth(mm(.1))
    board.Add(edge)
for zone in board.Zones():
    if zone.GetLayer() in (p.In1_Cu, p.In2_Cu):
        poly = zone.Outline()
        poly.RemoveAllContours()
        poly.NewOutline()
        for point in outline:
            poly.Append(V(*point))


def place(ref, value, library, x, y, angle, names, maker="", mpn=""):
    lib, name = library.split(":")
    folder = Path("Quantz.pretty").resolve() if lib == "Quantz" else Path("/usr/share/kicad/footprints") / (lib + ".pretty")
    fp = p.FootprintLoad(str(folder), name)
    fp.SetFPID(p.LIB_ID(lib, name))
    fp.SetReference(ref)
    fp.SetValue(value)
    fp.SetPosition(V(x, y))
    fp.SetOrientationDegrees(angle)
    fp.Reference().SetVisible(False)
    fp.Value().SetVisible(False)
    board.Add(fp)
    pads = dict(enumerate(names.split(), 1))
    assert set(pads) == {int(pad.GetNumber()) for pad in fp.Pads()}
    for pad in fp.Pads():
        net = pads[int(pad.GetNumber())]
        if net == "-":
            continue
        if board.FindNet(net) is None:
            board.Add(p.NETINFO_ITEM(board, net))
        pad.SetNet(board.FindNet(net))
    parts[ref] = dict(val=value, fp=library, mpn=mpn, mfr=maker, group="Wireless",
                      pads=pads, x=x, y=y, angle=angle)


place("A1", "XIAO ESP32C3", "Quantz:XIAO_C3_THT", 10.5, 60, 0,
      "- - RADIO_TX RADIO_RX - - - - - - - RF_3V3 GND RF_5V", "Seeed Studio", "113991054")
place("U11", "TXU0202", "Package_SO:VSSOP-8_2.3x2mm_P0.5mm", 27, 64, 90,
      "RADIO_TX GND 3V3 PA10 PA9 PC7 RF_3V3 RADIO_RX", "Texas Instruments", "TXU0202DCUR")
place("R48", "10k", "Resistor_SMD:R_0603_1608Metric", 30, 59, 0,
      "PC7 GND", "Yageo", "RC0603FR-0710KL")
for ref, rail, x, y in (("C46", "3V3", 27.5, 67.5), ("C47", "RF_3V3", 25, 60)):
    place(ref, "100nF", "Capacitor_SMD:C_0402_1005Metric", x, y, 0, rail + " GND",
          "Samsung", "CL05B104KO5NNNC")
place("J10", "RADIO POWER", "Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical",
      26, 32, 0, "VBUS1 RF_IN", "Adam Tech", "PH1-02-UA")
place("D8", "SS34", "Diode_SMD:D_SMA", 16, 36, 0, "RF_5V RF_IN", "Vishay", "SS34-E3/57T")
place("C48", "10uF", "Capacitor_SMD:C_0805_2012Metric", 8, 45, 0, "RF_5V GND",
      "Samsung", "CL21A106KOQNNNE")
for i, y in enumerate((26, 92), 5):
    place("MH" + str(i), "M2", "MountingHole:MountingHole_2.2mm_M2_Pad", 4, y, 0, "GND")
for i, (net, x) in enumerate(zip(("RF_3V3", "RADIO_TX", "RADIO_RX", "GND"), (10, 15, 20, 25)), 8):
    place("TP" + str(i), net, "TestPoint:TestPoint_Pad_D1.0mm", x, 80, 0, net)


def pad(key):
    ref, pin = key.split(".")
    return board.FindFootprintByReference(ref).FindPadByNumber(pin)


def connect(a, b, width=.2):
    start, end = pad(a), pad(b)
    name = start.GetNetname()
    assert name and name == end.GetNetname(), (a, b)
    def position(item):
        x, y = item.GetPosition()
        return x / 1e6, y / 1e6, 0
    assert route(board, name, position(start), position(end), 2, width, wing=True), (a, b)


# Ground and main 3V3 terminate in their respective inner planes.
for key, x, y in (("U11.2", 26.75, 66.45), ("C46.1", 26.15, 67.5), ("C46.2", 28.85, 67.5),
                  ("C47.2", 26.4, 60), ("R48.2", 32, 59),
                  ("C48.2", 10.4, 45), ("TP11.1", 25, 81.3)):
    land = pad(key)
    via = p.PCB_VIA(board)
    via.SetPosition(V(x, y))
    via.SetWidth(p.F_Cu, mm(.5))
    via.SetDrill(mm(.3))
    via.SetNet(land.GetNet())
    board.Add(via)
    stub = p.PCB_TRACK(board)
    stub.SetLayer(p.F_Cu)
    stub.SetNet(land.GetNet())
    stub.SetStart(land.GetPosition())
    stub.SetEnd(V(x, y))
    stub.SetWidth(mm(.2 if key == "U11.2" else .3))
    board.Add(stub)

for a, b in (("U11.3", "C46.1"), ("U11.7", "C47.1"),
             ("U11.6", "R48.1"), ("U11.5", "JH1.17"), ("U11.4", "JH1.18"),
             ("U11.8", "A1.4"), ("U11.1", "A1.3"), ("R48.1", "JH1.16"),
             ("A1.12", "C47.1"), ("A1.3", "TP9.1"), ("A1.4", "TP10.1"),
             ("A1.12", "TP8.1")):
    connect(a, b)
for a, b in (("JH1.1", "J10.1"), ("J10.2", "D8.2"), ("D8.1", "C48.1"), ("C48.1", "A1.14")):
    connect(a, b, .6)


def label(text, x, y, height=.85):
    item = p.PCB_TEXT(board)
    item.SetText(text)
    item.SetPosition(V(x, y))
    item.SetLayer(p.F_SilkS)
    item.SetTextSize(V(height, height))
    item.SetTextThickness(mm(.15 * height))
    board.Add(item)


label("RADIO POWER", 19, 26, 1.25)
label("J10  /  FIT FOR J1", 15, 30)
label("OPEN FOR USB3", 15, 32)
label("USB3   /   SERVICE", 13, 49, 1)
label("WI-FI   +   BLE", 17, 74, 1.4)
for text, x in zip(("3V3", "TX", "RX", "GND"), (10, 15, 20, 25)):
    label(text, x, 78)
label("RADIO UART   /   115200", 17.5, 85)
label("TX > PA10    RX < PA9", 17.5, 88)
Path("parts.json").write_text(json.dumps(parts, indent=1))
save(board)
