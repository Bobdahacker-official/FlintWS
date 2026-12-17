"""C1 carrier circuit. Coordinates in mm from the front left, positive Y to rear.
The same pad dictionary drives the KiCad circuit, PCB and purchasing outputs.
"""

from pathlib import Path
import csv
from layout import mounts, buttons

root = Path(__file__).resolve().parent
parts = {}


def add(ref, val, fp, x, y, nets, angle=0, back=False):
    assert ref not in parts, ref
    if isinstance(nets, str):
        nets = dict(enumerate(nets.split(), 1))
    parts[ref] = (
        val,
        fp,
        x,
        y,
        {str(p): ("" if n in ("NC", "-") else n) for p, n in nets.items()},
        angle,
        back,
    )


def rc(ref, val, x, y, a, b="GND", angle=0, size="0402", back=False):
    lib = "Resistor_SMD:R" if ref[0] == "R" else "Capacitor_SMD:C"
    code = {"0402": "1005", "0603": "1608", "0805": "2012", "1206": "3216"}[size]
    add(
        ref,
        val,
        lib + "_" + size + "_" + code + "Metric",
        x,
        y,
        {1: a, 2: b},
        angle,
        back,
    )


def sh(ref, val, x, y, nets, angle=0):
    n = len(nets.split())
    add(
        ref,
        val,
        f"Connector_JST:JST_SH_BM0{n}B-SRSS-TB_1x0{n}-1MP_P1.00mm_Vertical",
        x,
        y,
        dict(enumerate(nets.split(), 1)) | {"MP": "GND"},
        angle,
    )


# CM3588 DXF, component side viewed from above and rotated 90 degrees CCW.
# Pad 1 at module x +1.355, y +9.8 from each centre.
with (root / "contacts.csv").open() as f:
    contacts = list(csv.DictReader(f))
for i in range(4):
    ref = "CN" + str(i + 1)
    add(
        ref,
        "DF40HC(3.0)-100DS-0.4V(51)",
        "Quantz:DF40HC_100DS",
        91.5 - (47.2746 if i < 2 else 23.1746),
        19.5 + (52.145 if i % 2 else 2.855),
        {r["pin"]: r["carrier net"] for r in contacts if r["socket"] == ref},
    )
for i, (x, y) in enumerate(
    mounts + [(x, y) for x in (29.5, 88.5) for y in (22.5, 71.5)]
):
    add(
        "MH" + str(i + 1),
        "M3" if i < 4 else "M2",
        "MountingHole:MountingHole_" + ("3.2mm_M3" if i < 4 else "2.2mm_M2"),
        x,
        y,
        {},
    )
with (root / "gpio.csv").open() as f:
    add(
        "J9",
        "GPIO 2x20",
        "Connector_PinHeader_2.54mm:PinHeader_2x20_P2.54mm_Vertical",
        104.73,
        72.13,
        {r["pin"]: r["signal"] for r in csv.DictReader(f)},
    )
# Connector pins are numbered from the vendor mating drawings.
add(
    "J1",
    "48406-0001",
    "Connector_USB:USB3_A_Molex_48406-0001_Horizontal_Stacked",
    14.5,
    8.9,
    "VB_B B_DM B_DP GND B_RX_N B_RX_P GND B_TX_N B_TX_P VB_A A_DM A_DP GND A_RX_N A_RX_P GND A_TX_N A_TX_P GND",
)
add(
    "J2",
    "61400826021",
    "Quantz:Wuerth_61400826021_C1",
    37.5,
    12.6,
    "VB_D D_DM D_DP GND VB_E E_DM E_DP GND GND",
)


def usbc(bus, cc1, cc2, ss):
    d = {"S1": "GND"}
    for row in "AB":
        for n in (1, 12):
            d[row + str(n)] = "GND"
        for n in (4, 9):
            d[row + str(n)] = bus
        d[row + "5"] = cc1 if row == "A" else cc2
        for n, label in [
            (6, "C_DP"),
            (7, "C_DM"),
            (8, "SBU1" if row == "A" else "SBU2"),
        ]:
            d[row + str(n)] = label if ss else "-"
        if ss:
            for n, signal in [(2, "TX1_P"), (3, "TX1_N"), (10, "RX2_N"), (11, "RX2_P")]:
                if row == "B":
                    signal = signal.translate(str.maketrans("12", "21"))
                d[row + str(n)] = "C_" + signal
    return d


add(
    "J3",
    "12401548E4-2A",
    "Connector_USB:USB_C_Receptacle_Amphenol_12401548E4-2A",
    62,
    4.35,
    usbc("C_VBUS", "CC1", "CC2", True),
)
add(
    "J4",
    "DM3AT-SF-PEJM5",
    "Connector_Card:microSD_HC_Hirose_DM3AT-SF-PEJM5",
    83.25,
    8.7,
    "SD2 SD3 CMD SDV SD_CLK GND SD0 SD1 DET_N GND GND",
)
rc("R1", "22R", 81.7, 63, "CLK", "SD_CLK")
rc("C1", "100n", 83, 18.6, "SDV")
rc("C2", "10u", 85.4, 18.8, "SDV", size="0603")
add(
    "J5",
    "USB4105-GF-A",
    "Connector_USB:USB_C_Receptacle_GCT_USB4105-xx-A_16P_TopMnt_Horizontal",
    16,
    92.325,
    usbc("PD_IN", "PD_CC1", "PD_CC2", False),
    180,
)
for i, x in enumerate((38, 63)):
    n = "H" + str(i) + "_"
    seq = []
    for lane in (2, 1, 0, 3):
        seq.extend([n + str(lane) + "_P", "GND", n + str(lane) + "_N"])
    seq += [n + "CEC", "-", n + "DDC_SCL", n + "DDC_SDA", "GND", n + "5V", n + "HPD_IN"]
    add(
        "J" + str(6 + i),
        "10029449-001RLF",
        "Connector_Video:HDMI_A_Amphenol_10029449-x01xLF_Horizontal",
        x,
        92.5,
        dict(enumerate(seq, 1)) | {"SH": "GND"},
        180,
    )
    # Open drain DDC translation with high-side and low-side pullups.
    for j, sig in enumerate(("SCL", "SDA")):
        xj = x - 5 + 5 * j
        add(
            "Q" + str(5 + 2 * i + j),
            "BSS138",
            "Package_TO_SOT_SMD:SOT-23",
            xj,
            81.9,
            "3V3 " + n + sig + " " + n + "DDC_" + sig,
        )
        rc("R" + str(20 + 6 * i + 2 * j), "4k7", xj, 79.5, n + sig, "3V3")
        rc("R" + str(21 + 6 * i + 2 * j), "2k2", xj, 84.3, n + "DDC_" + sig, n + "5V")
    rc("R" + str(24 + i * 6), "10k", x + 4, 81.5, n + "HPD_IN", n + "HPD")
    rc("R" + str(25 + i * 6), "18k", x + 4, 79.6, n + "HPD")
    add(
        "F" + str(i + 1),
        "1206L010YR 100mA",
        "Fuse:Fuse_1206_3216Metric",
        x + 5,
        84.2,
        "5V " + n + "5V",
    )
add(
    "J8",
    "LPJM4938GENL",
    "Quantz:LPJM4938GENL",
    91,
    86.5,
    "M0_P M0_N M1_P M1_N M2_P M2_N M3_P M3_N CT0 CT1 LED_G LED25 LED_Y LED10 GND",
)
for i in range(2):
    rc("C" + str(3 + i), "100n", 89 + 3 * i, 75.8, "CT" + str(i))
    rc("R" + str(2 + i), "560R", 95 + 2.3 * i, 75.8, "3V3", ["LED_G", "LED_Y"][i])
# M.2 Key M. Module TX goes to PET, RX to PER, as on CM3588 SDK sheet 13.
m = {i: "-" for i in range(1, 76) if i not in range(59, 67)}
for i in (1, 7, 13, 19, 25, 31, 37, 43, 49, 51, 57, 71, 73, 75):
    m[i] = "GND"
for i in (2, 4, 10, 12, 14, 16, 18, 70, 72, 74):
    m[i] = "3V3"
for lane in range(4):
    for p, role in ((47, "TX"), (41, "RX")):
        for shift, pol in ((0, "P"), (2, "N")):
            m[p - 12 * lane - shift] = f"N{lane}_{role}_{pol}"
m.update(
    {50: "NVME_RESET_N", 52: "NVME_REQ_N", 55: "SSDCLK_P", 53: "SSDCLK_N", "SH": "GND"}
)
add("J10", "1-2199230-4", "Quantz:M2_Key_M", 94.7, 42, m, 0, True)
add("MH9", "M2 x 2.5 mm SMT SSD", "Quantz:M2_Boss", 15, 42, "GND", 0, True)
# M.2 Key E 2230, WLAN via PCIe and Bluetooth via USB.
e = {i: "-" for i in range(1, 76) if i not in range(24, 32)}
for i in (1, 7, 18, 33, 39, 45, 51, 57, 63, 69, 75):
    e[i] = "GND"
for i in (2, 4, 72, 74):
    e[i] = "3V3"
e.update(
    {
        3: "BT_DP",
        5: "BT_DM",
        35: "W_TX_P",
        37: "W_TX_N",
        41: "W_RX_P",
        43: "W_RX_N",
        47: "W_REF_P",
        49: "W_REF_N",
        52: "WLAN_RESET_N",
        "SH": "GND",
    }
)
add("J11", "1-2199230-1", "Quantz:M2_Key_E", 79, 66.5, e, 0, True)
add("MH10", "M2 x 2.5 mm SMT radio", "Quantz:M2_Boss", 49.3, 66.5, "GND", 0, True)
for i, (ref, action, y, _) in enumerate(buttons):
    add(
        ref,
        "EVQ-PUJ02K " + action,
        "Button_Switch_SMD:Panasonic_EVQPUJ_EVQPUA",
        111.95,
        y,
        ["POWER_N", "RESET_N", "MASK_N", "REC_N"][i] + " GND",
        -90,
    )
add(
    "BT1",
    "Keystone 3000 CR1220",
    "Battery:BatteryHolder_Keystone_3000_1x12mm",
    98.7,
    11.8,
    "BAT GND",
    90,
)
add("D1", "BAT54J", "Diode_SMD:D_SOD-323", 94, 21, "VBAT BAT")
rc("C5", "100n", 91.8, 22, "VBAT", angle=90)
sh("J12", "Debug 3.3V", 68, 15, "GND DBG_TX DBG_RX")
# XIAO RP2040 powered by its own USB cable from J13. VBUS stays off its 5V pad.
add(
    "U1",
    "XIAO RP2040",
    "Quantz:XIAO_RP2040",
    13,
    42,
    "NTC PWM_GATE RESET_GATE TACH SDA SCL AUX_PWM STRAP SPI_SCK SPI_MISO SPI_MOSI MCU_3V3 GND -",
)
sh("J13", "RP2040 USB", 12, 56, "VB_MCU MCU_DM MCU_DP GND")
sh("J14", "PWM fan", 14.5, 26, "GND 5V TACH FAN_PWM")
sh("J15", "10k NTC B3950", 6, 26, "NTC GND")
sh("J16", "Aux SPI PWM", 25, 45, "GND PWM_OUT SPI_SCK SPI_MISO SPI_MOSI", 90)
rc("R4", "10k", 3, 54, "MCU_3V3", "NTC")
rc("C6", "100n", 3, 51, "NTC")
rc("R5", "10k", 3, 41, "TACH", "MCU_3V3", 90)
for i, y in enumerate([47, 43]):
    gate, drain = [("PWM_GATE", "FAN_PWM"), ("RESET_GATE", "RESET_N")][i]
    add(
        "Q" + str(i + 1),
        "2N7002",
        "Package_TO_SOT_SMD:SOT-23",
        2,
        y,
        f"GATE{i} GND " + drain,
    )
    rc("R" + str(6 + i * 2), "100R", 2, y + 1.37, gate, "GATE" + str(i), 90)
    rc("R" + str(7 + i * 2), "100k", 2, y - 1.85, "GATE" + str(i), angle=90)
rc("R10", "4k7", 8.7, 38, "SDA", "MCU_3V3")
rc("R11", "4k7", 8.7, 36.6, "SCL", "MCU_3V3")
rc("R12", "330R", 8.7, 34.2, "AUX_PWM", "PWM_OUT")
sh("J17", "Service", 23, 30, "STRAP GND")
rc("R13", "10k", 23, 33, "STRAP", "MCU_3V3")
# 5 mOhm, four-wire current sense on the entire carrier input.
add(
    "R14",
    "WSK2512R0050FEA 5m 1%",
    "Resistor_SMD:R_Shunt_Vishay_WSK2512_6332Metric_T1.19mm",
    15,
    72,
    "VPRE IS_P IS_N VIN",
)
add(
    "U6",
    "INA226AIDGS",
    "Package_SO:VSSOP-10_3x3mm_P0.5mm",
    15,
    65.5,
    "GND GND ALERT_N SDA SCL MCU_3V3 GND VIN IS_N IS_P",
    90,
)
rc("C7", "100n", 15, 61.5, "MCU_3V3")
rc("R15", "10k", 11.5, 65.5, "ALERT_N", "MCU_3V3", 90)
rc("C8", "10n", 15, 69.1, "IS_P", "IS_N")
# Boot NOR, dedicated 1.8 V rail and strap resistors.
add(
    "U7",
    "W25Q128JWSIQ",
    "Package_SO:SOIC-8_5.3x5.3mm_P1.27mm",
    47,
    31,
    "FSCS_N FS1 FS2 GND FS0 FSCLK FS3 FLASH_1V8",
    90,
)
add(
    "U8",
    "TLV75518PDBV",
    "Package_TO_SOT_SMD:SOT-23-5",
    55,
    30,
    "3V3 GND 3V3 - FLASH_1V8",
)
rc("C9", "1u", 55, 32.5, "3V3")
rc("C10", "1u", 55, 27.6, "FLASH_1V8")
rc("C11", "100n", 44.8, 35.9, "FLASH_1V8")
for i, net in enumerate(("FSCS_N", "FS2", "FS3")):
    rc("R" + str(16 + i), "10k", 43 + i * 2.3, 37.6, net, "FLASH_1V8")
# USB-PD. STUSB4500 POWER_OK2 sinks the common FET gate on a PDO2 match.
add(
    "U3",
    "STUSB4500QTR",
    "Package_DFN_QFN:QFN-24-1EP_4x4mm_P0.5mm_EP2.7x2.7mm",
    16,
    82,
    "PD_CC1 PD_CC1 - PD_CC2 PD_CC2 PD_RST PD_SCL PD_SDA - GND - GND GND - - - - PD_SENSE - PDO2_N VREG12 GND VREG27 PD_IN GND",
)
for i, (x, y, n) in enumerate(
    [(12, 83, "VREG12"), (12, 81.5, "VREG27"), (16, 86, "PD_IN")]
):
    rc("C" + str(12 + i), "1u 25V", x, y, n, size="0603")
rc("R32", "1k", 19.9, 84.7, "PD_IN", "PD_SENSE")
rc("R33", "100k", 19.9, 83, "PD_RST")
rc("R34", "100k", 10.8, 80, "PF_GATE", "PF_SOURCE")
rc("R35", "10k", 10.8, 78.6, "PF_GATE", "PDO2_N")
add("D2", "BZT52C10", "Diode_SMD:D_SOD-123", 6, 79.6, "PF_SOURCE PF_GATE")
so = "Package_SO:SOIC-8_3.9x4.9mm_P1.27mm"
for i, n in enumerate(("PD_IN", "VPRE")):
    add(
        "Q" + str(3 + i),
        "AO4407A",
        so,
        5.4,
        84.55 - i * 10,
        "PF_SOURCE PF_SOURCE PF_SOURCE PF_GATE " + " ".join([n] * 4),
        90 if i == 0 else -90,
    )
# NVM programming pads. Fixture supplies the I2C pull-ups during provisioning.
for i, n in enumerate(["GND", "PD_SDA", "PD_SCL", "PD_RST", "PDO2_N"]):
    add("TP" + str(i + 1), n, "TestPoint:TestPoint_Pad_D1.0mm", 22.5 + 1.8 * i, 89, n)
# RECOM RPM modules. Local sense ties to output. Leave trim and sequencing pins open.
for i, (x, y, rail) in enumerate([(20, 63, "5V"), (94.7, 62, "3V3")]):
    pins = {a + str(j): "GND" for a in "ABCDE" for j in range(1, 6)}
    pins.update(
        A1="VIN",
        A2="VIN",
        A5=rail,
        B5=rail,
        C5=rail,
        C1="-",
        D1="-",
        E1="-",
        E2="-",
        E5="-",
    )
    add(
        "U" + str(4 + i),
        "RPM5.0-6.0" if i == 0 else "RPM3.3-6.0",
        "Converter_DCDC:Converter_DCDC_RECOM_RPMx.x-x.0",
        x,
        y,
        pins,
        angle=180 if i else 0,
        back=True,
    )
    for j, (dx, dy, n, val) in enumerate(
        [
            (-3, 7.4, "VIN", "10u 25V"),
            (3, 7.4, rail, "22u 10V"),
            (3, 10, rail, "22u 10V"),
        ]
    ):
        rc("C" + str(15 + i * 3 + j), val, x + dx, y + dy, n, size="1206", back=True)
# USB2514B in internal self-powered configuration. 24 MHz with 12 pF load.
add(
    "U2",
    "USB2514B-I-M2",
    "Package_DFN_QFN:QFN-36-1EP_6x6mm_P0.5mm_EP3.7x3.7mm",
    33,
    29,
    "D_DM D_DP E_DM E_DP 3V3 BT_DM BT_DP MCU_DM MCU_DP 3V3 GND PWR1 OC1_N CRFILT 3V3 PWR2 OC2_N PWR3 OC3_N PWR4 OC4_N NON_REM1 3V3 CFG0 CFG1 HUB_RST HUB_VDET LOCAL_PWR 3V3 HUB_DM HUB_DP XO XI PLLF RBIAS 3V3 GND",
)
for i, (n, x, y) in enumerate(
    [
        ("3V3", 28.6, 27),
        ("3V3", 32, 22.4),
        ("3V3", 34.2, 22.4),
        ("3V3", 37.6, 27),
        ("3V3", 37.6, 29),
        ("3V3", 30, 31.4),
        ("CRFILT", 32, 20.7),
        ("PLLF", 32.3, 31.7),
    ]
):
    rc("C" + str(21 + i), "100n", x, y, n)
add(
    "Y1",
    "24MHz CL12p",
    "Crystal:Crystal_SMD_3225-4Pin_3.2x2.5mm",
    35,
    34,
    "XI GND XO GND",
)
rc("C29", "18p", 32, 34, "XI")
rc("C30", "18p", 38, 34, "XO")
rc("R36", "12k 1%", 30, 33, "RBIAS")
for i, (n, v, pull) in enumerate(
    [
        ("CFG0", "10k", "GND"),
        ("CFG1", "10k", "GND"),
        ("LOCAL_PWR", "10k", "3V3"),
        ("NON_REM1", "10k", "GND"),
        ("HUB_VDET", "10k", "5V"),
        ("HUB_VDET", "15k", "GND"),
        ("HUB_RST", "10k", "EN_HUB"),
        ("OC3_N", "10k", "3V3"),
        ("OC4_N", "10k", "3V3"),
    ]
):
    rc("R" + str(37 + i), v, 40.4 if i < 5 else 42.7, 25 + 1.55 * (i % 5), n, pull)
rc("C31", "100n", 42.7, 31.2, "HUB_RST")
# Active-high dual current switches. USB3 uses the higher limit pair.
for i, (x, y, en, out, oc) in enumerate(
    [
        (16, 19, ["EN_SS1", "EN_SS2"], ["VB_A", "VB_B"], ["OC_A", "OC_B"]),
        (42, 17.2, ["PWR1", "PWR2"], ["VB_D", "VB_E"], ["OC1_N", "OC2_N"]),
    ]
):
    add(
        "U" + str(9 + i),
        ["TPS2066D", "TPS2052BD"][i],
        so,
        x,
        y,
        " ".join(["GND", "5V", en[0], en[1], oc[1], out[1], out[0], oc[0]]),
    )
    rc("C" + str(32 + i), "1u", x - 5, y, "5V", angle=90)
    for j, vbus in enumerate(out):
        rc(
            "C" + str(34 + 2 * i + j),
            "47u 10V",
            x + 5.6,
            y - 1 + j * 2.7,
            vbus,
            size="1206",
        )
        rc("R" + str(46 + 2 * i + j), "10k", x - 2.3 + j * 2.6, y + 3.9, oc[j], "3V3")
add(
    "U11",
    "FUSB302BMPX",
    "Package_DFN_QFN:WQFN-14-1EP_2.5x2.5mm_P0.5mm_EP1.45x1.45mm",
    61,
    13.5,
    "CC2 C_VBUS 3V3 3V3 IRQ_CC SCL_CC SDA_CC GND GND CC1 CC1 5V 5V CC2 GND",
)
rc("C38", "100n", 58, 13.5, "3V3")
rc("C39", "1u", 58, 15, "5V")
for i, net in enumerate(("IRQ_CC", "SDA_CC", "SCL_CC")):
    rc("R" + str(50 + i), "4k7", 59 + i * 2.1, 16.8, net, "3V3")
add(
    "U12",
    "TPS2051BDBV",
    "Package_TO_SOT_SMD:SOT-23-5",
    13,
    60,
    "VB_MCU GND OC4_N PWR4 5V",
)
rc("C40", "10u", 10, 60, "VB_MCU")
rc("C41", "1u", 16, 59, "5V")
# Output disconnect on J3. AP22811AW5 with reverse current blocking.
add(
    "U13",
    "AP22811AW5",
    "Package_TO_SOT_SMD:SOT-23-5",
    53,
    11,
    "C_VBUS GND - VBUS_SRC 5V",
)
rc("R53", "100k", 53, 13.4, "VBUS_SRC")
rc("C42", "10u", 49.6, 11, "C_VBUS", size="0603")
rc("C43", "1u", 53, 8.3, "5V")
for i, n in enumerate(
    ("VBAT", "VIN", "3V3", "5V", "FLASH_1V8", "GND", "RUN_EN", "PWR3")
):
    add("TP" + str(i + 6), n, "TestPoint:TestPoint_Pad_D1.0mm", 20 + i * 2.1, 77, n)
# Common PCIe Gen3 source, PI6C557-05BLE. S2:S1:S0 = 011, 100 MHz, no SSC.
# Unused output pair 3 left open. Source terminations on the driver side.
add(
    "U14",
    "PI6C557-05BLE",
    "Package_SO:TSSOP-20_4.4x6.5mm_P0.65mm",
    70,
    48,
    "3V3 3V3 3V3 GND X25I X25O 3V3 3V3 GND IREF - - REF2_N REF2_P 3V3 GND REF1_N REF1_P REF0_N REF0_P",
)
add(
    "Y2",
    "25MHz CL8p",
    "Crystal:Crystal_SMD_3225-4Pin_3.2x2.5mm",
    62,
    48,
    "X25I GND X25O GND",
)
rc("C44", "12p", 62, 50.7, "X25I")
rc("C45", "12p", 62, 45.3, "X25O")
rc("R54", "475R 1%", 67, 43.3, "IREF")
for i, rail in enumerate(("CLK0", "CLK1", "SSDCLK")):
    for j, pol in enumerate("PN"):
        source = f"REF{i}_{pol}"
        y = 51.6 - i * 3.45 - j * 1.5
        rc("R" + str(55 + i * 4 + j * 2), "33R 1%", 76, y, source, rail + "_" + pol)
        rc("R" + str(56 + i * 4 + j * 2), "49R9 1%", 78.6, y, source)
for i, (x, y) in enumerate([(66.8, 52.8), (73.4, 53.2)]):
    rc("C" + str(46 + 2 * i), "100n", x, y, "3V3")
    rc("C" + str(47 + 2 * i), "1u", x, y + 1.4, "3V3")

# HDMI TX mode indication for the assembly fixture.
add("TP14", "TX0 mode", "TestPoint:TestPoint_Pad_D1.0mm", 53, 78, "H0_ON")
add("TP15", "TX1 mode", "TestPoint:TestPoint_Pad_D1.0mm", 55.5, 78, "H1_ON")

# Hold both active-high USB3 port switches off while the SoC pins float.
rc("R67", "100k", 10.85, 21.0, "EN_SS1")
rc("R68", "100k", 10.85, 22.6, "EN_SS2")
