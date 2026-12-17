"""Resolve physical module contacts and header signals before loading carrier.py."""

import csv, json, os
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
pins = json.loads(Path("cm3588.json").read_text())
links = {}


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
route(4, [52, 54, 56, 58, 60, 64, 66, 70], "SD2 SD3 CMD SDV CLK SD0 SD1 DET_N")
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
route(
    2,
    [65, 67, 71, 73, 53, 55, 59, 61, 90, 92],
    "C_TX1_P C_TX1_N C_RX1_P C_RX1_N C_TX2_P C_TX2_N C_RX2_P C_RX2_N C_DP C_DM",
)
route(4, [4, 6], "SBU1 SBU2")
route(2, [89, 91, 95, 97, 96, 98], "A_TX_P A_TX_N A_RX_P A_RX_N A_DP A_DM")
route(3, [33, 35, 21, 23], "B_TX_P B_TX_N B_RX_P B_RX_N")
route(4, [16, 18, 22, 24], "B_DP B_DM HUB_DP HUB_DM")
for lane, (rx, tx) in enumerate([(4, 22), (10, 28), (34, 46), (40, 52)]):
    for role, p in [("RX", rx), ("TX", tx)]:
        name = f"N{lane}_{role}"
        route(3, [p, p + 2], pair(name))
route(3, [16, 18, 58, 60], "CLK0_P CLK0_N CLK1_P CLK1_N")
route(3, [3, 5, 9, 11, 15, 17], "W_TX_P W_TX_N W_RX_P W_RX_N W_REF_P W_REF_N")
# Standard rail positions, FriendlyElec's 3V3 GPIO map.
header = "3V3 5V 1D7 5V 1D6 GND 3B2 0C5 GND 0C4 3C2 3B7 3C3 GND 1A7 3B3 3V3 3B4 1B2 GND 1B1 1B5 1B3 1B4 GND 1B0 1A0 1A1 3B5 GND 3B6 0C6 3B0 GND 3A0 3A3 3A4 3A1 GND 3A2".split()
for i, n in enumerate(header):
    if n in ["3V3", "5V", "GND"]:
        continue
    name = "GPIO" + n[0] + "_" + n[1:]
    [(c, p)] = [(c, p) for c, row in pins.items() for p, s in row.items() if s == name]
    route(c, [p], name)
    header[i] = name
route(1, [79, 81, 83, 85, 89, 93], "FS0 FS1 FS2 FS3 FSCLK FSCS_N")
with open("contacts.csv", "w") as f:
    wr = csv.writer(f, lineterminator="\n")
    wr.writerow(["socket", "pin", "module function", "carrier net"])
    for c, row in pins.items():
        assert len(row) == 100
        for p, s in row.items():
            n = "GND" if s == "GND" else links.get((c, p), "")
            wr.writerow(["CN" + c, p, s, n or "NC"])
with open("gpio.csv", "w") as f:
    f.write("pin,signal\n")
    for i, n in enumerate(header, 1):
        f.write(f"{i},{n}\n")
