"""Generate the interconnect sheet and pin review CSV. X blocks are functional
boundaries, not IC land patterns. CN and J9 pin numbers are physical."""

import csv, json, os, re, uuid
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
pins = json.loads(Path("cm3588.json").read_text())
links = {}
blocks = {}


def block(ref, name, nets):
    assert ref not in blocks
    blocks[ref] = (name, nets.split() if isinstance(nets, str) else nets)


def route(c, nums, nets):
    for p, n in zip(nums, nets.split(), strict=True):
        key = (str(c), str(p))
        assert key not in links, key
        assert pins[key[0]][key[1]] != "GND"
        links[key] = n


def pair(name):
    return name + "_P " + name + "_N"


route(1, range(1, 11), "VIN " * 10)
route(1, [15, 16, 17, 19, 20, 22], "MASK_N RESET_N POWER_N RUN_EN DBG_TX DBG_RX")
route(2, [1], "REC_N")
route(3, [100, 64, 96, 98, 39], "VBAT IRQ_CC SCL_CC SDA_CC VBUS_SRC")
route(3, [61, 81], "EN_SS1 EN_HUB")
route(4, [97], "EN_SS2")
route(3, [69, 67, 65], "NVME_RESET_N NVME_REQ_N WLAN_RESET_N")
route(
    1,
    [72, 74, 78, 80, 84, 86, 90, 92, 96, 98],
    "LED25 LED10 M0_P M0_N M1_P M1_N M2_P M2_N M3_P M3_N",
)
block(
    "X8",
    "J8  /  2.5G magnetics",
    "LED25 LED10 M0_P M0_N M1_P M1_N M2_P M2_N M3_P M3_N GND",
)
route(4, [52, 54, 56, 58, 60, 64, 66, 70], "SD2 SD3 CMD SDV CLK SD0 SD1 DET_N")
block("X4", "J4  /  microSD", "SD2 SD3 CMD SDV CLK GND SD0 SD1 DET_N")
for i in (0, 1):
    nets = (
        " ".join(pair("H%d_%d" % (i, j)) for j in (2, 1, 0, 3))
        + " "
        + " ".join("H%d_" % i + s for s in ("SCL", "SDA", "CEC", "ON"))
    )
    route(
        4,
        [x + (0 if i else 30) for x in [3, 5, 9, 11, 15, 17, 21, 23]]
        + [63 + i * 8, 65 + i * 8, 67 + i * 8, 69 + i * 8],
        nets,
    )
    route(3, [95 + 2 * i], f"H{i}_HPD")
    block(
        "X" + str(i + 6),
        f"J{i+6}  /  HDMI + DDC translation",
        nets + f" H{i}_HPD 5V GND",
    )
route(
    2,
    [65, 67, 71, 73, 53, 55, 59, 61, 90, 92],
    "C_TX1_P C_TX1_N C_RX1_P C_RX1_N C_TX2_P C_TX2_N C_RX2_P C_RX2_N C_DP C_DM",
)
route(4, [4, 6], "SBU1 SBU2")
block(
    "X3",
    "J3  /  DRD + FUSB302 + VBUS switch",
    "C_TX1_P C_TX1_N C_RX1_P C_RX1_N C_TX2_P C_TX2_N C_RX2_P C_RX2_N C_DP C_DM SBU1 SBU2 IRQ_CC SCL_CC SDA_CC VBUS_SRC 5V GND",
)
route(2, [89, 91, 95, 97, 96, 98], "A_TX_P A_TX_N A_RX_P A_RX_N A_DP A_DM")
route(3, [33, 35, 21, 23], "B_TX_P B_TX_N B_RX_P B_RX_N")
route(4, [16, 18, 22, 24], "B_DP B_DM HUB_DP HUB_DM")
block(
    "X1",
    "J1  /  stacked USB3 + load switches",
    "A_TX_P A_TX_N A_RX_P A_RX_N A_DP A_DM B_TX_P B_TX_N B_RX_P B_RX_N B_DP B_DM EN_SS1 EN_SS2 5V GND",
)
block(
    "X2",
    "USB2514B + J2 stacked USB2",
    "HUB_DP HUB_DM EN_HUB BT_DP BT_DM MCU_DP MCU_DM 3V3 5V GND",
)
nv = []
for lane, (rx, tx) in enumerate([(4, 22), (10, 28), (34, 46), (40, 52)]):
    for role, p in [("RX", rx), ("TX", tx)]:
        name = f"N{lane}_{role}"
        route(3, [p, p + 2], pair(name))
        nv.extend(pair(name).split())
route(3, [16, 18, 58, 60], "CLK0_P CLK0_N CLK1_P CLK1_N")
block(
    "X10",
    "J10  /  M.2 M 2280 + coupling",
    nv + "NVME_RESET_N NVME_REQ_N SSDCLK_P SSDCLK_N 3V3 GND".split(),
)
block(
    "X12",
    "100 MHz common PCIe clock tree",
    "CLK0_P CLK0_N CLK1_P CLK1_N SSDCLK_P SSDCLK_N 3V3 GND",
)
route(3, [3, 5, 9, 11, 15, 17], "W_TX_P W_TX_N W_RX_P W_RX_N W_REF_P W_REF_N")
block(
    "X11",
    "J11  /  M.2 E 2230 + RF",
    "W_TX_P W_TX_N W_RX_P W_RX_N W_REF_P W_REF_N BT_DP BT_DM WLAN_RESET_N 3V3 GND",
)
# Standard rail positions, FriendlyElec's 3V3 GPIO map.
header = "3V3 5V 1D7 5V 1D6 GND 3B2 0C5 GND 0C4 3C2 3B7 3C3 GND 1A7 3B3 3V3 3B4 1B2 GND 1B1 1B5 1B3 1B4 GND 1B0 1A0 1A1 3B5 GND 3B6 0C6 3B0 GND 3A0 3A3 3A4 3A1 GND 3A2".split()
for i, n in enumerate(header):
    if n in ["3V3", "5V", "GND"]:
        continue
    name = "GPIO" + n[0] + "_" + n[1:]
    [(c, p)] = [(c, p) for c, row in pins.items() for p, s in row.items() if s == name]
    route(c, [p], name)
    header[i] = name
block("J9", "Expansion  /  2 x 20", header)
route(1, [79, 81, 83, 85, 89, 93], "FS0 FS1 FS2 FS3 FSCLK FSCS_N")
block("X17", "1V8 SPI NOR + local regulator", "FS0 FS1 FS2 FS3 FSCLK FSCS_N VIN GND")
block("X5", "J5  /  PD sink + protected power tree", "VIN RUN_EN 5V 3V3 VPRE GND")
block("X13", "5 mOhm + INA226 at 40 hex", "VPRE VIN SDA SCL 3V3 GND")
block(
    "X14",
    "XIAO RP2040 + USB link",
    "NTC PWM_GATE RESET_GATE TACH SDA SCL AUX_PWM MCU_DP MCU_DM 5V GND",
)
block(
    "X15",
    "Fan, gate drivers, thermistor, AUX",
    "NTC PWM_GATE RESET_GATE RESET_N TACH AUX_PWM 5V 3V3 GND",
)
block(
    "X16",
    "Switches, debug and RTC cell",
    "VBAT MASK_N RESET_N POWER_N REC_N DBG_RX DBG_TX GND",
)
with open("contacts.csv", "w") as f:
    wr = csv.writer(f, lineterminator="\n")
    wr.writerow(["socket", "pin", "module function", "carrier net"])
    for c, row in pins.items():
        assert len(row) == 100
        nets = []
        for p, s in row.items():
            n = "GND" if s == "GND" else links.get((c, p), "")
            nets.append(n)
            wr.writerow(["CN" + c, p, s, n or "NC"])
        block("CN" + c, "CM3588  /  CON" + c, nets)
with open("gpio.csv", "w") as f:
    f.write("pin,signal\n")
    for i, n in enumerate(header, 1):
        f.write(f"{i},{n}\n")
allnets = [n for _, nets in blocks.values() for n in nets if n]
assert all(allnets.count(n) > 1 for n in allnets)
root = str(uuid.uuid5(uuid.NAMESPACE_URL, "quantz-c1"))
objs = []
lib = []


def uid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "quantz-c1/" + s))


def font(n):
    return f"(effects(font(size {n} {n})))"


def title(x, y, s, size):
    objs.append(
        f'(text "{s}" (at {x} {y} 0)(effects(font(size {size} {size}))(justify left))(uuid {uid(s)}))'
    )


def draw(ref, x, y):
    text, nets = blocks[ref]
    x = round(x / 1.27) * 1.27
    y = round(y / 1.27) * 1.27
    k = (len(nets) + 1) // 2
    h = k * 1.27
    sx = f'(symbol "{ref}" (pin_names(offset 0.7))(in_bom no)(on_board no)(property "Reference" "{ref}" (at 0 0 0){font(1.27)})(property "Value" "{text}" (at 0 0 0){font(1.27)})(symbol "{ref}_0_1"(rectangle(start -16.51 {h})(end 16.51 {-h})(stroke(width 0.25)(type default))(fill(type background))))(symbol "{ref}_1_1"'
    inst = f'(symbol(lib_id "C1:{ref}")(at {x:.2f} {y:.2f} 0)(unit 1)(in_bom no)(on_board no)(uuid {uid(ref)})(property "Reference" "{ref}" (at {x:.2f} {y-h-2:.2f} 0){font(1.27)})(property "Value" "{text}" (at {x:.2f} {y+h+2:.2f} 0){font(1.27)})'
    for i, net in enumerate(nets):
        side = i % 2
        dx = 20.32 * (2 * side - 1)
        dy = 1.27 * (k - 1 - 2 * (i // 2))
        pin = f"{ref}.{i+1}"
        sx += f'(pin passive line(at {dx} {dy:.2f} {180*side})(length 3.81)(name "~" {font(1)})(number "{i+1}" {font(1)}))'
        inst += f'(pin "{i+1}"(uuid {uid(pin)}))'
        pos = f"{x+dx:.2f} {y-dy:.2f}"
        if net:
            just = "left" if side else "right"
            objs.append(
                f'(label "{net}"(at {pos} {180*(1-side)})(effects(font(size 1 1))(justify {just} bottom))(uuid {uid(pin+"net")}))'
            )
        else:
            objs.append(f'(no_connect(at {pos})(uuid {uid(pin+"nc")}))')
    lib.append(sx + "))")
    objs.append(
        inst + f'(instances(project "C1"(path "/{root}"(reference "{ref}")(unit 1)))))'
    )


title(20, 18, "QUANTZ    /    C1     +     RK3588     /     INTERFACE DESIGN", 3.8)
title(
    20,
    28,
    "A   /   Module sockets     •     physical contact numbering, keyed by contacts.csv",
    2,
)
for i in range(4):
    draw("CN" + str(i + 1), 80 + 145 * i, 104)
title(
    20,
    183,
    "B   /   Carrier functions     •     X blocks use logical terminals only. J9 uses physical pin numbers.",
    2,
)
for i, ref in enumerate([r for r in blocks if not r.startswith("CN")]):
    draw(ref, 56 + (i % 6) * 95, 221 + i // 6 * 68)
title(
    20,
    405,
    "REV A     /     System interconnect     /     Complete circuit design, power conversion and routing before fabrication.",
    1.6,
)
Path("C1.kicad_sym").write_text(
    "(kicad_symbol_lib(version 20231120)(generator quantz)\n" + "\n".join(lib) + ")"
)
sheet = f'(kicad_sch(version 20231120)(generator quantz)(uuid {root})(paper "A2")(lib_symbols '
sheet += (
    "\n".join(v.replace('(symbol "', '(symbol "C1:', 1) for v in lib)
    + ")\n"
    + "\n".join(objs)
    + '\n(sheet_instances(path "/"(page "1"))))'
)
Path("C1.kicad_sch").write_text(sheet)
