"""C1 electrical schematic. Create named, numbered KiCad symbols and net labels."""

import uuid, re, os, math
from pathlib import Path
from carrier import root, parts, contacts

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
        name = "~" if short else net or "NC"
        if ref.startswith("CN"):
            name = contacts[(int(ref[-1]) - 1) * 100 + int(pin) - 1][
                "module function"
            ].split("/")[0][:18]
        body += f'(pin passive line(at {a:.2f} {b:.2f} {side*180})(length 3.81)(name "{name}" {fx(.89)})(number "{pin}" {fx(.92)}))'
        key = ref + "." + pin
        instance += f'(pin "{pin}"(uuid {uid(key)}))'
        loc = f"{x+a:.2f} {y-b:.2f}"
        if net:
            just = "left" if side else "right"
            objects.append(
                f'(global_label "{net}"(shape bidirectional)(at {loc} {180-180*side})(effects(font(size 1 1))(justify {just}))(uuid {uid(key+"label")}))'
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


title(25, 24, "QUANTZ  /  C1      •      RK3588     /     REV A", 5)
title(
    25,
    42,
    "01    COMPUTE MODULE    /    CN1 – CN4                                         02    STORAGE AND RADIO                                      03    EXPANSION AND I/O",
    2.6,
)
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
title(25, 217, "04    POWER DELIVERY, REGULATORS AND CURRENT MONITORING", 2.9)
title(600, 217, "05    SUPERVISOR, STORAGE AND USB CONTROL", 2.9)
chips = [
    "U3",
    "U4",
    "U5",
    "U6",
    "Q3",
    "Q4",
    "U14",
    "U1",
    "U2",
    "U7",
    "U8",
    "U9",
    "U10",
    "U11",
    "U12",
    "U13",
]
for i, r in enumerate(chips):
    sym(r, 60 + i * 71, 253)
title(25, 304, "06    ACCESSORIES, SWITCHES, CLOCKS AND SUPPORT CIRCUITS", 2.9)
other = [
    r
    for r in parts
    if r not in top + chips and not re.fullmatch(r"[CRT][0-9]+|TP[0-9]+|MH[0-9]+", r)
]
for i, r in enumerate(other):
    sym(r, 60 + i % 14 * 82, 330 + i // 14 * 36)
title(25, 396, "07    RESISTORS AND KELVIN SENSE", 2.7)
title(25, 550, "08    DECOUPLING AND FILTERS", 2.7)
title(25, 676, "09    PRODUCTION TEST AND MOUNTING", 2.7)
for pattern, y in [("R", 415), ("C", 570), ("TP|MH", 697)]:
    group = sorted(
        (r for r in parts if re.fullmatch(f"({pattern})[0-9]+", r)),
        key=lambda r: (re.match("[A-Z]+", r)[0], int(re.search("[0-9]+", r)[0])),
    )
    for i, r in enumerate(group):
        sym(r, 60 + i % 14 * 82, y + i // 14 * 27)
assert len(symbols) == len(parts)
Path("C1.kicad_sym").write_text(
    "(kicad_symbol_lib(version 20231120)(generator quantz)\n"
    + "\n".join(symbols)
    + ")\n"
)
sheet = f'(kicad_sch(version 20231120)(generator quantz)(uuid {page})(paper "A0")(lib_symbols '
sheet += (
    "\n".join(v.replace('(symbol "', '(symbol "C1:', 1) for v in symbols)
    + ")\n"
    + "\n".join(objects)
    + '\n(sheet_instances(path "/"(page "1"))))'
)
Path("C1.kicad_sch").write_text(sheet)
