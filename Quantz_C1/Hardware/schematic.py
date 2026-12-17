"""C1 electrical schematic. Create named, numbered KiCad symbols and net labels."""

import uuid, re, os, math
from pathlib import Path
from carrier import root, parts
from pinout import functions, roles, audit

audit()

os.chdir(root)


def uid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "quantz-c1/pcb/" + s))


page = uid("page")
objects = []
symbols = []


def fx(size, hide=False):
    return f"(effects (font (size {size} {size}))" + (" hide" if hide else "") + ")"


def title(x, y, s, size):
    objects.append(
        f'(text "{s}" (at {x} {y} 0)(effects(font(size {size} {size}))(justify left))(uuid {uid(s)}))'
    )


def wire(a, b, c, d):
    return f"(polyline(pts(xy {a} {b})(xy {c} {d}))(stroke(width 0.25)(type default))(fill(type none)))"


def sym(ref, x, y):
    val, fp, _, _, pins, *rest = parts[ref]
    short = len(pins) <= 2
    w = 2.54 if short else (16.51 if ref.startswith("CN") else 10.16)
    k = math.ceil(len(pins) / 2)
    h = max(1.27, k * 1.27)
    x, y = round(x / 1.27) * 1.27, round(y / 1.27) * 1.27
    prefix = re.match("[A-Z]+", ref)[0]
    body = f'(symbol "{ref}"(pin_names(offset 0.65))(in_bom yes)(on_board yes)'
    instance = f'(symbol (lib_id "C1:{ref}")(at {x:.2f} {y:.2f} 0)(unit 1)(in_bom yes)(on_board yes)(dnp no)(uuid {uid(ref)})'
    for k1, (a, b) in enumerate(
        [("Reference", prefix), ("Value", val), ("Footprint", fp)]
    ):
        body += f'(property "{a}" "{b}" (at 0 0 0) {fx(1.27,k1>1)})'
        ty = y + (-1 if not k1 else 1) * (h + 2.4)
        instance += f'(property "{a}" "{ref if not k1 else b}"(at {x:.2f} {ty:.2f} 0){fx(1.27,k1>1)})'
    if prefix == "C":
        art = (
            wire(-0.55, -1.7, -0.55, 1.7)
            + wire(0.55, -1.7, 0.55, 1.7)
            + wire(-w, 0, -0.55, 0)
            + wire(0.55, 0, w, 0)
        )
    else:
        art = f"(rectangle(start {-w} {h})(end {w} {-h})(stroke(width .23)(type default))(fill(type background)))"
    body += f'(symbol "{ref}_0_1" {art})(symbol "{ref}_1_1"'
    for i, (pin, net) in enumerate(pins.items()):
        side = i % 2
        a = (w + 3.81) * (2 * side - 1)
        b = (k - 1 - 2 * (i // 2)) * 1.27
        name = functions.get((ref, pin), "~" if short else net or "RSVD")
        name = name.split("/")[0][: 18 if ref.startswith("CN") else 12]
        kind = roles[ref, pin]
        body += f'(pin {kind} line(at {a:.2f} {b:.2f} {side*180})(length 3.81)(name "{name}" {fx(.89)})(number "{pin}" {fx(.92)}))'
        key = ref + "." + pin
        instance += f'(pin "{pin}"(uuid {uid(key)}))'
        loc = f"{x+a:.2f} {y-b:.2f}"
        if net:
            end = f"{x+a+(2*side-1)*2.54:.2f} {y-b:.2f}"
            objects.append(
                f'(wire(pts(xy {loc})(xy {end}))(stroke(width 0)(type default))(uuid {uid(key+"wire")}))'
            )
            just = "left" if side else "right"
            objects.append(
                f'(global_label "{net}"(shape bidirectional)(at {end} {180-180*side})(effects(font(size 1 1))(justify {just}))(uuid {uid(key+"label")}))'
            )
        else:
            objects.append(f'(no_connect(at {loc})(uuid {uid(key+"nc")}))')
    if prefix == "TP" or ref in {"MH" + str(i) for i in range(1, 9)}:
        instance = instance.replace("(in_bom yes)", "(in_bom no)")
    symbols.append(body + "))")
    objects.append(
        instance
        + f'(instances(project "C1"(path "/{page}"(reference "{ref}")(unit 1)))))'
    )


title(25, 24, "QUANTZ  /  C1      •      RK3588     /     REV A2", 5)
title(25, 42, "01   /   CM3588 MODULE SOCKETS", 2.8)
title(450, 42, "02   /   NVMe, RADIO AND GPIO", 2.8)
title(797, 42, "03   /   EXTERNAL INTERFACES", 2.8)
top = [
    "CN1",
    "CN2",
    "CN3",
    "CN4",
    "J10",
    "J11",
    "J9",
    "J1",
    "J2",
    "J3",
    "J4",
    "J5",
    "J6",
    "J7",
    "J8",
]
for i, r in enumerate(top[:7]):
    sym(r, 70 + 107 * i, 122)
for i, r in enumerate(top[7:]):
    sym(r, 833 + (i % 4) * 86, 88 + (i // 4) * 73)


def numbered(prefix, start, end):
    return [prefix + str(i) for i in range(start, end + 1)]


def panel(column, row, label, primary, rows):
    left = 24 + 386 * column
    top_y = 211 + 149 * row
    title(left, top_y, label, 2.6)
    objects.append(
        f'(polyline (pts (xy {left} {top_y+5}) (xy {left+370} {top_y+5}))(stroke(width 0.3)(type solid))(fill(type none))(uuid {uid(label+"rule")}))'
    )
    y0 = top_y + 12
    for items in [primary] + rows:
        assert 1 <= len(items) <= 5
        h = max(1.27 * math.ceil(len(parts[r][4]) / 2) for r in items)
        for i, r in enumerate(items):
            assert r not in placed, r
            sym(r, left + 37 + 74 * i, y0 + h + 4)
            placed.add(r)
        y0 += 2 * h + 14
    assert y0 <= top_y + 149, label


placed = set(top)
panel(
    0,
    0,
    "04   /   USB PD INPUT     •     PDO2   12 V   3 A",
    ["U3", "Q3", "Q4", "D2"],
    [numbered("R", 32, 35), numbered("C", 12, 14), numbered("TP", 1, 5)],
)
panel(
    1,
    0,
    "05   /   5 V AND 3.3 V CONVERTERS",
    ["U4", "U5"],
    [numbered("C", 15, 17), numbered("C", 18, 20), numbered("TP", 7, 11)],
)
panel(
    2,
    0,
    "06   /   KELVIN SHUNT     •     I²C 0x40     •     RTC",
    ["R14", "U6", "R15", "C7", "C8"],
    [["BT1", "D1", "C5", "TP6"], ["TP12", "SW1", "SW2", "SW3", "SW4"]],
)
panel(
    0,
    1,
    "07   /   RP2040     •     FAN, NTC AND SERVICE",
    ["U1", "J13", "J14", "J15", "J16"],
    [["J17", "Q1", "Q2", "C6"], numbered("R", 4, 8), numbered("R", 9, 13)],
)
panel(
    1,
    1,
    "08   /   USB HUB     •     24 MHz     •     SELF POWERED",
    ["U2", "Y1", "C29", "C30", "R36"],
    [
        numbered("C", 21, 25),
        numbered("C", 26, 28) + ["C31", "TP13"],
        numbered("R", 37, 41),
        numbered("R", 42, 45),
    ],
)
panel(
    2,
    1,
    "09   /   USB PORT SWITCHES     •     J1, J2 AND J13",
    ["U9", "U10", "U12"],
    [
        ["C32", "C34", "C35", "R46", "R47"],
        ["C33", "C36", "C37", "R48", "R49"],
        ["R67", "R68", "C40", "C41"],
    ],
)
panel(
    0,
    2,
    "10   /   USB TYPE-C     •     CC AND VBUS",
    ["U11", "U13"],
    [["C38", "C39", "C42", "C43"], numbered("R", 50, 53)],
)
panel(
    1,
    2,
    "11   /   PCIe REFERENCE     •     25 MHz TO 100 MHz",
    ["U14", "Y2", "C44", "C45", "R54"],
    [
        numbered("R", 55, 58),
        numbered("R", 59, 62),
        numbered("R", 63, 66),
        numbered("C", 46, 49),
    ],
)
panel(
    2,
    2,
    "12   /   1.8 V BOOT NOR     •     microSD     •     UART",
    ["U7", "U8", "J12"],
    [numbered("C", 9, 11), numbered("R", 16, 18), ["R1", "C1", "C2"]],
)
for i in range(2):
    panel(
        i,
        3,
        f"{13+i}   /   HDMI {i}     •     DDC, HPD AND PORT POWER",
        numbered("Q", 5 + 2 * i, 6 + 2 * i) + [f"F{i+1}", f"TP{14+i}"],
        [numbered("R", 20 + i * 6, 23 + i * 6), numbered("R", 24 + i * 6, 25 + i * 6)],
    )
panel(
    2,
    3,
    "15   /   ETHERNET     •     MOUNTING",
    ["C3", "C4", "R2", "R3"],
    [numbered("MH", 1, 5), numbered("MH", 6, 10)],
)
assert placed == set(parts), set(parts) - placed

assert len(symbols) == len(parts)
Path("C1.kicad_sym").write_text(
    "(kicad_symbol_lib(version 20231120)(generator quantz)\n"
    + "\n".join(symbols)
    + ")\n"
)
sheet = f'(kicad_sch(version 20231120)(generator quantz)(uuid {page})(paper "A0")(title_block (title "Quantz C1 Carrier")(rev "A2"))(lib_symbols '
sheet += (
    "\n".join(v.replace('(symbol "', '(symbol "C1:', 1) for v in symbols)
    + ")\n"
    + "\n".join(objects)
    + '\n(sheet_instances(path "/"(page "1"))))'
)
Path("C1.kicad_sch").write_text(sheet)
