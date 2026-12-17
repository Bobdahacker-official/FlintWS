# Quantz C1 · Rev A2 carrier PCB

**[Download the KiCad project](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Hardware/Quantz-C1-KiCad.zip)** · [Board](C1.kicad_pcb) · [Circuit PDF](C1.pdf) · [Schematic](C1.kicad_sch) · [Net endpoints](Netlist.csv) · [Pin review](PinReview.csv)

[Fabrication files](C1-Fabrication.zip) · [Assembly files](C1-Assembly.zip) · [Manufacturing notes](Manufacturing.md)

[Component placement](BOM.csv) · [SMD positions](C1-position.csv) · [Grouped parts](parts.csv) · [CM3588 contacts](contacts.csv) · [GPIO](gpio.csv) · [Pair lengths](Pairs.csv) · [3D gallery](gallery/)

The 114 × 96 × 1.6 mm carrier takes a FriendlyElec CM3588 with the RK3588, LPDDR4X, eMMC, RTC and Ethernet controller. The standard assembly uses 8 GB RAM and 64 GB eMMC. Four 3.2 mm mounting holes sit 5 mm from the corners. Four M2 holes secure the compute module. The component coordinates use the front left corner as the origin, with Y increasing toward the rear.

## Port map

| Reference | Connector | Electrical path |
|---|---|---|
| J1 | Molex 48406-0001 stacked USB 3 | Two host links, TPS2066D dual VBUS switch at U9 |
| J2 | Würth 61400826021 stacked USB 2 | USB2514B hub ports 1 and 2, TPS2052BD switch at U10 |
| J3 | Amphenol USB-C data and recovery | Type-C0 dual role, FUSB302B CC control and AP22811A VBUS switch |
| J4 | Hirose microSD | 22 Ω series clock resistor, detect switch, SDV bypass |
| J5 | GCT USB-C power | STUSB4500 fixed PDO2 at 12 V, 3 A |
| J6, J7 | Two full-size HDMI outputs | 25 mm spacing, BSS138 DDC translation, HPD dividers and 100 mA PTCs |
| J8 | LPJM4938GENL Ethernet | Four MDI pairs, integrated magnetics and activity LEDs |
| J9 | 40-pin expansion | Pin 1 faces the rear. Use [GPIO numbering](gpio.csv) for alternate functions |
| J10 | M.2 M 2280 on underside | PCIe Gen3 ×4 to CN3, common clock from U14, M2 boss MH9 |
| J11 | M.2 E 2230 on underside | AX210 WLAN over PCIe and Bluetooth on hub port 3, M2 boss MH10 |
| J12 | 3.3 V debug UART | Ground, transmit, receive |
| J13 | Internal USB harness | Hub port 4 to the XIAO USB connector. U12 switches the harness supply |
| J14, J15 | Cooling | 5 V four-wire PWM fan and 10 kΩ B3950 thermistor |
| J16, J17 | Auxiliary and service | PWM and SPI header, supervisor service strap |

The front USB stacks sit on 23 mm centres. Power, reset, MaskROM and recovery switches line the right edge. J5 powers the carrier during USB recovery through J3.

## Power and boot

J5 requires an adapter advertising a fixed 12 V profile with at least 3 A. A supply offering only 5, 9, 15 and 20 V leaves the switched input off. U3 pulls POWER_OK2 low on the second PD contract. Q3 and Q4 form a back-to-back switch with a 10 V gate clamp. R14 senses the entire switched input using a 5 mΩ four-terminal shunt. U6 is an INA226 at address 0x40. The two underside RECOM converters U4 and U5 derive 5 V and 3.3 V directly from VIN. [Fixture settings and test points](../Factory/#power-fixture) cover PD programming and the rail sequence.

U8 supplies 1.8 V to the 128 Mbit W25Q128JW boot flash on FSPI M1. The [bootloader build](../Factory/build-loader.sh) reserves two independent environment sectors for the A/B boot policy. BT1 takes a CR1220. D1 isolates the cell from VBAT_RTC at CN3 pin 100.

## Clocks and supervisor

U14 uses Y2 at 25 MHz, a 475 Ω reference resistor and mode 011 to distribute 100 MHz to the two CM3588 PCIe PHY inputs and the SSD. Y1 supplies the USB2514B with 24 MHz. TP14 and TP15 expose HDMI mode signals.

| XIAO RP2040 | Connection |
|---|---|
| D0 | Thermistor divider with 10 kΩ pull-up and 100 nF filter |
| D1 | Q1 open-drain fan PWM. Releasing the line selects full speed |
| D2 | Q2 open-drain host reset |
| D3 | Fan tachometer with 10 kΩ pull-up to MCU 3.3 V |
| D4, D5 | INA226 SDA and SCL with 4.7 kΩ pull-ups |
| D6 | Auxiliary PWM through 330 Ω |
| D7 | Service strap to ground, sampled at reset |
| D8–D10 | SPI clock, MISO and MOSI |

## Copper and assembly

The [16-layer construction](Stackup.csv) uses five ground planes and three supply planes. The six internal routing layers sit between continuous reference planes. Specify 0.40 mm vias with 0.20 mm drills, IPC-4761 Type VII filled and capped via-in-pad, 0.078 mm minimum trace width and 0.12 mm spacing.

[Pairs.csv](Pairs.csv) reports the 45 pairs from the KiCad PCB. Lengths sum the planar segments and the used copper-centre span of each via. The release check requires a shared main routing layer, matching via spans, at most two vias per leg and at most 0.05 mm intra-pair copper length difference. A via in a pad may connect to that surface with no track on it. REF0 through REF2 are short source termination networks. The farthest return column gives the largest distance from a signal via to its nearest ground via or plated ground pin.

[Impedance.csv](Impedance.csv) lists two-dimensional odd-mode estimates for straight symmetric striplines. [The solver](impedance.py) uses the nominal dielectric, rectangular foil, grounded reference planes and two grid resolutions. Spacing varies at bends, tuning sections and pin escapes. Connector paths, unused barrel stubs and laminate dispersion require separate channel analysis. [Manufacturing.md](Manufacturing.md) specifies panel coupons and first-article checks.

## Schematic and assembly checks

The circuit PDF groups 195 references into 15 sections. [PinReview.csv](PinReview.csv) records package functions, electrical roles, net names and reasons for open contacts. [Netlist.csv](Netlist.csv) groups the actual endpoints by net. [pinout.py](pinout.py) checks the power path, clock and data polarity at the storage socket, radio interface, hub filters and port switches. R14 pin 4 marks the switched supply entry for ERC. The shunt pad order is current in, positive sense, negative sense and current out.

The socket land patterns follow [TE 2199230, sheet 3](https://www.te.com/commerce/DocumentDelivery/DDEController?Action=srchrtrv&DocFormat=pdf&DocLang=English&DocNm=2199230&DocType=Customer+Drawing&PartCntxt=2199230-4). J10 contact 51 is ground. J11 contact 21 is open for the [AX210 2230](https://up-shop.org/PL/mpattachment/file/download/id/670/). C27 and C28 each connect 100 nF directly between the corresponding [USB2514B](https://www.microchip.com/en-us/product/USB2514B) filter net and ground. R67 and R68 hold the two USB 3 port enables low through reset.

## Rebuilding the project

Open [C1.kicad_pro](C1.kicad_pro) in KiCad 9 to edit the board and circuit directly. For a scripted rebuild, use the Debian KiCad 9 footprint libraries and Python bindings with python3-numpy and python3-scipy. Run these commands from Hardware.

```sh
/usr/bin/python3 board.py
/usr/bin/python3 release.py
```

The release script runs ERC, DRC and schematic parity, compares every pin with the exported KiCad netlist, and reconciles the fit list with KiCad positions before creating the three ZIP files.

The generator rewrites the PCB and schematic from [carrier.py](carrier.py), [placement.json](placement.json) and the tuned copper in [C1.routes](C1.routes). The saved routing is keyed to the pad map. The optional `--reroute` flag invokes the C++17 grid router to compute a new initial layout. Run `/usr/bin/python3 export.py` to refresh the pair report after direct PCB edits.

The [module drawing](https://wiki.friendlyelec.com/wiki/images/f/f5/CM3588_2309_DXF.zip), [carrier drawing](https://wiki.friendlyelec.com/wiki/images/f/fe/CM3588_NAS_SDK_2309_DXF.zip), [pinout](https://wiki.friendlyelec.com/wiki/images/3/37/CM3588_Pinout_Interfaces.pdf), [module circuit](https://wiki.friendlyelec.com/wiki/images/0/00/CM3588_2309_SCH.PDF) and [NAS carrier circuit](https://wiki.friendlyelec.com/wiki/images/1/15/CM3588_NAS_SDK_2309_SCH.PDF) define the module interface. CN1–CN4 each use two 50-contact rows on 0.4 mm pitch with 2.71 mm row spacing. The module drawing maps to carrier coordinates as X = 91.5 − Ymodule and Y = 19.5 + Xmodule.
