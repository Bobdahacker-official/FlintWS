"""Package terminal names and ERC roles are independent of PCB net names.

The explicit open-contact list is part of the circuit, not derived from a missing
net. A newly opened pin or missing pad must stop generation.
"""

import csv
from collections import defaultdict

from carrier import parts, contacts

functions = {}
roles = defaultdict(lambda: "passive")
opens = {}


def pins(ref, labels, **types):
    if isinstance(labels, str):
        labels = dict(enumerate(labels.split(), 1))
    assert set(map(str, labels)) == set(parts[ref][4]), ref
    for p, label in labels.items():
        functions[ref, str(p)] = label
    for role, numbers in types.items():
        for p in numbers.split():
            assert (ref, p) in functions and (ref, p) not in roles
            roles[ref, p] = role


def omit(ref, numbers, why):
    for p in numbers.split():
        assert (ref, p) not in opens
        opens[ref, p] = why


for row in contacts:
    functions[row["socket"], row["pin"]] = row["module function"]

for socket, spare in enumerate(
    [
        "14 18 21 23 25 26 27 28 29 30 31 32 35 36 37 38 41 42 43 44 47 48 49 50 53 54 55 56 59 60 61 62 65 66 67 68 71 75 87 95 97 99",
        "2 3 4 5 6 7 8 11 12 13 14 17 18 19 20 23 24 25 26 29 30 31 32 35 36 37 38 41 42 43 44 47 48 49 50 54 56 60 62 66 68 72 74 77 78 79 80 83 84 85 86",
        "27 29 41 43 45 47 51 53 55 57 63 66 68 77 79 87 89 99",
        "10 12 27 28 29 30 34 36 40 42 46 48 57 59 72 74 76 78 79 81 84 85 99 100",
    ],
    1,
):
    omit(f"CN{socket}", spare, "Module function unused on carrier")

pins(
    "U1",
    "D0 D1 D2 D3 D4 D5 D6 D7 D8 D9 D10 3V3 GND 5V",
    input="1 4 8 10",
    output="2 3 7 9 11",
    bidirectional="5 6",
    power_out="12",
    power_in="13",
)
omit("U1", "14", "USB harness supplies XIAO through receptacle")
pins(
    "U2",
    "DM1 DP1 DM2 DP2 VDDA DM3 DP3 DM4 DP4 VDDA TEST PWR1 OCS1_N CRFILT VDD PWR2 OCS2_N PWR3 OCS3_N PWR4 OCS4_N NONREM1 VDD CFG_SEL0 CFG_SEL1 RESET_N VBUS_DET LOCAL_PWR VDDA DM_UP DP_UP XTALOUT XTALIN PLLFILT RBIAS VDDA EP",
    power_in="5 10 15 23 29 36 37",
    power_out="14 34",
    input="11 13 17 19 21 22 24 25 26 27 28 33",
    output="12 16 18 20 32",
    bidirectional="1 2 3 4 6 7 8 9 30 31",
)
pins(
    "U3",
    "CC1DB CC1 NC CC2 CC2DB RESET SCL SDA DISCH GND ATTACH ADDR0 ADDR1 POWER_OK3 GPIO SNK_EN A_B_SIDE VBUS_VS ALERT POWER_OK2 VREG1V2 VSYS VREG2V7 VDD EP",
    input="6 7 12 13 18",
    bidirectional="2 4 8",
    power_in="10 22 24 25",
    power_out="21 23",
    open_collector="9 11 14 15 16 17 19 20",
)
omit("U3", "3", "Reserved by ST")
omit("U3", "9", "Internal discharge through VBUS_VS")
omit("U3", "11 15 17 19", "Standalone sink, no MCU status interface")
omit("U3", "14 16", "Only POWER_OK2 enables Q3 and Q4")
for ref in ["U4", "U5"]:
    names = {a + str(i): "GND" for a in "ABCDE" for i in range(1, 6)}
    names.update(
        A1="VIN",
        A2="VIN",
        A5="VOUT",
        B5="VOUT",
        C5="SENSE",
        C1="CTRL",
        D1="PGOOD",
        E1="SEQ",
        E2="NC",
        E5="TRIM",
    )
    pins(
        ref,
        names,
        power_in=" ".join(p for p, v in names.items() if v in ("GND", "VIN")),
        power_out="A5",
        input="C1 C5",
        open_collector="D1",
    )
    for p, reason in zip(
        "C1 D1 E1 E2 E5".split(),
        [
            "Internal enable bias",
            "Power-good output unused",
            "Default start time",
            "Reserved by RECOM",
            "Nominal fixed output voltage",
        ],
    ):
        omit(ref, p, reason)
pins(
    "U6",
    "A1 A0 ALERT SDA SCL VS GND VBUS IN- IN+",
    input="1 2 5 8 9 10",
    power_in="6 7",
    open_collector="3",
    bidirectional="4",
)
pins(
    "U7",
    "CS_N IO1 IO2 GND IO0 CLK IO3 VCC",
    power_in="4 8",
    input="1 6",
    bidirectional="2 3 5 7",
)
pins("U8", "IN GND EN NC OUT", power_in="1 2", input="3", power_out="5")
omit("U8", "4", "No internal connection")
for ref in ("U9", "U10"):
    pins(
        ref,
        "GND IN EN1 EN2 OC2_N OUT2 OUT1 OC1_N",
        power_in="1 2",
        power_out="6 7",
        input="3 4",
        open_collector="5 8",
    )
pins(
    "U11",
    "CC2 VBUS VDD VDD INT_N SCL SDA GND GND CC1 CC1 VCONN VCONN CC2 EP",
    bidirectional="1 7 10 11 14",
    input="2 6",
    open_collector="5",
    power_in="3 4 8 9 12 13 15",
)
for ref in ("U12", "U13"):
    pins(
        ref,
        "OUT GND FAULT_N EN IN",
        power_out="1",
        power_in="2 5",
        open_collector="3",
        input="4",
    )
omit("U13", "3", "Optional flag output, autonomous current limiting")
pins(
    "U14",
    "VDDXD S0 S1 S2 X1 X2 PD_N OE GND IREF CLK3_N CLK3_P CLK2_N CLK2_P VDDODA GND CLK1_N CLK1_P CLK0_N CLK0_P",
    power_in="1 9 15 16",
    input="2 3 4 5 7 8",
    output="6 10 11 12 13 14 17 18 19 20",
)
omit("U14", "11 12", "Fourth differential clock output unused")
for i in range(1, 9):
    pins(
        f"Q{i}",
        "S S S G D D D D" if i in (3, 4) else "G S D",
        input="4" if i in (3, 4) else "1",
    )
for i in (1, 2):
    pins(f"D{i}", "K A")
    pins(f"Y{i}", "X1 CASE X2 CASE")
# ERC entry to the switched VIN domain is the load terminal of the shunt.
pins("R14", "I+ S+ S- I-", power_out="4")
pins("BT1", "+ -")
pins("J1", ("VBUS D- D+ GND SSRX- SSRX+ GND SSTX- SSTX+ " * 2) + "SH")
pins("J2", "VBUS D- D+ GND VBUS D- D+ GND SH")
pins("J4", "DAT2 DAT3 CMD VDD CLK GND DAT0 DAT1 CD SW SH")
pins("J8", "TD1+ TD1- TD2+ TD2- TD3+ TD3- TD4+ TD4- CT1 CT2 G_A G_K Y_A Y_K SH")
for ref in ("J3", "J5"):
    names = {"S1": "SH"}
    for row, signals in zip(
        "AB", ["TX1+ TX1- CC1 SBU1 RX2- RX2+", "TX2+ TX2- CC2 SBU2 RX1- RX1+"]
    ):
        labels = "GND {} {} VBUS {} D+ D- {} VBUS {} {} GND".format(*signals.split())
        for i, label in enumerate(labels.split(), 1):
            if ref == "J3" or i not in (2, 3, 10, 11):
                names[row + str(i)] = label
    pins(ref, names, power_out="A1 A4" if ref == "J5" else "")
omit("J5", "A6 B6 A7 B7 A8 B8", "Power-only receptacle")
for ref in ("J6", "J7"):
    labels = "D2+ SH2 D2- D1+ SH1 D1- D0+ SH0 D0- CLK+ SHC CLK- CEC HEAC+ SCL SDA GND +5V HPD".split()
    pins(ref, dict(enumerate(labels, 1)) | {"SH": "SH"})
    omit(ref, "14", "HDMI Ethernet and ARC unused")
for i, labels in enumerate(
    [
        "GND TX RX",
        "VBUS D- D+ GND",
        "GND +5V TACH PWM",
        "NTC GND",
        "GND PWM SCK MISO MOSI",
        "STRAP GND",
    ],
    12,
):
    pins(f"J{i}", dict(enumerate(labels.split(), 1)) | {"MP": "SH"})

omit(
    "J10",
    "6 20 22 24 26 28 30 32 34 36 46 48 56 58 67",
    "Reserved contacts on PCIe storage socket",
)
omit(
    "J10", "8 38 40 42 44 54 68 69", "No activity LED, SATA, SMBus, wake or sleep clock"
)
omit(
    "J11",
    "6 8 9 10 11 12 13 14 15 16 17 19 20 22 23 32 34 36 38 40 42 44 46 48 50 53 54 55 56 58 59 60 61 62 64 65 66 67 68 70 71 73",
    "PCIe and USB radio, optional sidebands and alternate interfaces unused",
)


# Contact names from the host side of the Intel AX210 2230 and CM3588
# NAS SDK M-key drawings. Keep the keyed gaps absent from the pad tables.
def socket(ref, gap, grounds, supplies, named):
    labels = {p: "RSVD" for p in range(1, 76) if p not in gap}
    labels.update({p: "GND" for p in grounds})
    labels.update({p: "3.3V" for p in supplies})
    labels.update(named)
    labels["SH"] = "SH"
    pins(ref, labels)
    for p, name in labels.items():
        if name in ("GND", "SH", "3.3V"):
            require(ref, str(p), "3V3" if name == "3.3V" else "GND")


def require(ref, pin, expected):
    actual = parts[ref][4][str(pin)]
    if actual != expected:
        raise ValueError(f"{ref}.{pin} requires {expected}, got {actual}")


storage = {
    8: "DAS_N",
    38: "DEVSLP",
    40: "SMBCLK",
    42: "SMBDATA",
    44: "ALERT_N",
    50: "PERST_N",
    52: "CLKREQ_N",
    53: "REFCLKN",
    54: "PEWAKE_N",
    55: "REFCLKP",
    68: "SUSCLK",
    69: "PEDET",
}
for lane, first in enumerate([39, 27, 15, 3]):
    for offset, role, label in [(0, "RX", "PER"), (6, "TX", "PET")]:
        for step, pol in [(0, "N"), (2, "P")]:
            p = first + offset + step
            storage[p] = f"{label}{pol}{lane}"
            require("J10", p, f"N{lane}_{role}_{pol}")
socket(
    "J10",
    range(59, 67),
    [1, 7, 13, 19, 25, 31, 37, 43, 49, 51, 57, 71, 73, 75],
    [2, 4, 10, 12, 14, 16, 18, 70, 72, 74],
    storage,
)
socket(
    "J11",
    range(24, 32),
    [1, 7, 18, 33, 39, 45, 51, 57, 63, 69, 75],
    [2, 4, 72, 74],
    {
        3: "USB_D+",
        5: "USB_D-",
        6: "LED1",
        16: "LED2",
        21: "NC",
        35: "PETP0",
        37: "PETN0",
        40: "CLINK_DATA",
        41: "PERP0",
        42: "CLINK_CLK",
        43: "PERN0",
        44: "COEX3",
        46: "COEX2",
        47: "REFCLKP0",
        48: "COEX1",
        49: "REFCLKN0",
        50: "SUSCLK",
        52: "PERST0_N",
        53: "CLKREQ0_N",
        54: "W_DISABLE2_N",
        55: "PEWAKE0_N",
        56: "W_DISABLE1_N",
        59: "PETP1",
        61: "PETN1",
        65: "PERP1",
        67: "PERN1",
        68: "CLKREQ1_N",
        70: "PEWAKE1_N",
        71: "REFCLKP1",
        73: "REFCLKN1",
    },
)
omit("J11", "21", "AX210 2230 no-connect")


# Validate the current path before declaring R14.4 to be the ERC entry to VIN.
def check_paths():
    for ref, expected in {
        "J5": {
            "A4": "PD_IN",
            "A9": "PD_IN",
            "B4": "PD_IN",
            "B9": "PD_IN",
            "A5": "PD_CC1",
            "B5": "PD_CC2",
        },
        "U3": {
            1: "PD_CC1",
            2: "PD_CC1",
            4: "PD_CC2",
            5: "PD_CC2",
            18: "PD_SENSE",
            20: "PDO2_N",
            22: "GND",
            24: "PD_IN",
        },
        "R34": {1: "PF_GATE", 2: "PF_SOURCE"},
        "R35": {1: "PF_GATE", 2: "PDO2_N"},
        "D2": {1: "PF_SOURCE", 2: "PF_GATE"},
        "R14": {1: "VPRE", 2: "IS_P", 3: "IS_N", 4: "VIN"},
        "U6": {1: "GND", 2: "GND", 6: "MCU_3V3", 8: "VIN", 9: "IS_N", 10: "IS_P"},
        "U2": {
            6: "BT_DM",
            7: "BT_DP",
            8: "MCU_DM",
            9: "MCU_DP",
            14: "CRFILT",
            20: "PWR4",
            21: "OC4_N",
            34: "PLLF",
            37: "GND",
        },
        "U9": {2: "5V", 3: "EN_SS1", 4: "EN_SS2", 6: "VB_B", 7: "VB_A"},
        "U10": {2: "5V", 3: "PWR1", 4: "PWR2", 6: "VB_E", 7: "VB_D"},
        "U12": {1: "VB_MCU", 3: "OC4_N", 4: "PWR4", 5: "5V"},
        "U13": {1: "C_VBUS", 4: "VBUS_SRC", 5: "5V"},
        "J10": {50: "NVME_RESET_N", 52: "NVME_REQ_N", 53: "SSDCLK_N", 55: "SSDCLK_P"},
        "J11": {
            3: "BT_DP",
            5: "BT_DM",
            35: "W_TX_P",
            37: "W_TX_N",
            41: "W_RX_P",
            43: "W_RX_N",
            47: "W_REF_P",
            49: "W_REF_N",
            52: "WLAN_RESET_N",
        },
        "R67": {1: "EN_SS1", 2: "GND"},
        "R68": {1: "EN_SS2", 2: "GND"},
    }.items():
        for p, n in expected.items():
            require(ref, p, n)
    for ref, drain in [("Q3", "PD_IN"), ("Q4", "VPRE")]:
        for p in range(1, 9):
            require(ref, p, "PF_SOURCE" if p < 4 else "PF_GATE" if p == 4 else drain)
    for ref, rail in [("U4", "5V"), ("U5", "3V3")]:
        for p in ["A1", "A2"]:
            require(ref, p, "VIN")
        for p in ["A5", "B5", "C5"]:
            require(ref, p, rail)
    for ref, n in [("C27", "CRFILT"), ("C28", "PLLF")]:
        require(ref, 1, n)
        require(ref, 2, "GND")
        if parts[ref][0] != "100n":
            raise ValueError(f"{ref} must match USB2514B filter specification")


def audit():
    check_paths()
    grouped = defaultdict(list)
    actual = set()
    with open("PinReview.csv", "w") as stream:
        w = csv.writer(stream, lineterminator="\n")
        w.writerow(
            [
                "Reference",
                "Pin",
                "Function",
                "ERC type",
                "Net",
                "Reason for open contact",
            ]
        )
        for ref, (_, _, _, _, nets, *_) in parts.items():
            for p, n in nets.items():
                key = ref, p
                if n:
                    grouped[n].append(f"{ref}.{p}")
                else:
                    actual.add(key)
                w.writerow(
                    [
                        ref,
                        p,
                        functions.get(key, n or "Unused"),
                        roles[key],
                        n,
                        opens.get(key, ""),
                    ]
                )
    if actual != set(opens):
        raise ValueError(f"Open contact list changed: {actual ^ set(opens)}")
    with open("Netlist.csv", "w") as stream:
        w = csv.writer(stream, lineterminator="\n")
        w.writerow(["Net", "Count", "Endpoints"])
        for n, nodes in sorted(grouped.items()):
            if len({s.split(".")[0] for s in nodes}) < 2:
                raise ValueError(f"{n} has no other component: {nodes}")
            w.writerow([n, len(nodes), " ".join(nodes)])
