# Quantz M1 · Rev E

![Populated board with XIAO ESP32-C3 at the left](docs/assembled.png)

[Case only](Case/) · [Complete assembly](Full/) · [Firmware](firmware/) · [Download ZIP](Quantz_M1.zip) · [Gallery](gallery/) · [Design checks](docs/VERIFICATION.md)

Rev E combines the STM32H743VIT6 with a Seeed XIAO ESP32C3 on a 99 × 96 mm four-layer board. It carries 2.4 GHz Wi-Fi, Bluetooth LE, three USB-C sockets, 10/100 Ethernet, two classic CAN channels, RS-485, microSD and 128 MiB QSPI NOR. Of the 37 port pins on JH1 and JH2, three are shared with the radio.

## Ports and startup

| Connector | Function |
|---|---|
| J1 on the upper edge | Main 5 V input and FreeRTOS USB serial console. Type `help` for the command list. |
| J2 beside J1 | Second independent STM32 full-speed PHY with manual device or host selection. The supplied firmware leaves the port idle. |
| USB3 on A1, left edge | ESP32-C3 USB serial/JTAG, recovery and radio programming. Remove the J10 shunt before connecting this cable. |

Mount A1 on two seven-position 2.54 mm pin strips with USB-C facing left. Attach its external antenna. Fit the J10 shunt for operation from J1 alone. Open J10 for separate USB power. A battery alone powers the STM32 side. TP8 through TP11 expose the radio supply, TX, RX and ground. The radio board has its own regulator.

Program both images during assembly using the [factory instructions](firmware/README.md). On J1, try `version`, `status`, `scan` and `ble on`. Hold USER at reset to keep the UART isolated. The driver uses PA9, PA10 and PC7 on JH1. [Electrical decisions](docs/DECISIONS.md) · [Pin assignments](docs/PIN_SOURCES.md)

![Front and rear PCB artwork](docs/Quantz_M1.png)

## Open the design

Open **quantz_m1.kicad_pro** in KiCad 9. The routed layout is **quantz_m1.kicad_pcb**. The file **pre.kicad_pcb** is a routing input only. The project contains its own schematic library, DSJ-14 footprint and a set of simplified VRML models. Standard library paths use the Linux KiCad 9 installation. On other systems adjust the standard entries in fp-lib-table to match the local footprint library.

| Task | Files |
|---|---|
| Inspect the hardware | [Schematic source](quantz_m1.kicad_sch), [PCB](quantz_m1.kicad_pcb), [pin ledger](docs/pinout.csv), [datasheets and AF selections](docs/PIN_SOURCES.md) |
| Review fabrication | [Gerbers, drill files and maps](gerbers/), [stack and process notes](docs/DECISIONS.md), [DRC](docs/drc.txt) |
| Populate the board | [Grouped BOM](docs/bom.csv), [assembly accessories](docs/assembly_extras.csv), [component positions](docs/placement.csv), [raw KiCad positions](docs/kicad_positions.csv), [assembly drawing](docs/assembly.pdf) |
| Explore the layout | [Assembled perspective](docs/assembled.png), [bare front](docs/top.png), [bare reverse](docs/bottom.png), [21 views](gallery/README.md) |

## Default setup

Bridge JP1 and JP2 from pad 1 to pad 2 for USB-C 2 device mode. Leave JP3 open. JP4, JP5 and JP6 select 120 Ω termination at CAN1, CAN2 and RS-485 respectively. Leave them open except at physical bus ends. Supply the board through J1 using a suitable 5 V source. J2 in device mode does not power the board. J8 takes a protected single-cell LiPo with positive on pin 1. See [power and role selection](docs/DECISIONS.md) before switching modes or connecting a cell. Host mode requires a regulated external 5 V at VSYS.

Use J9 with 3.3 V SWD logic, pin 1 SWCLK, 2 GND, 3 SWDIO. TP5 is NRST. Header labels are on the reverse. The assembly drawing shows all reference designators. KiCad coordinates in placement.csv use mm, X right and Y up, so Y is negative below the top edge. The source database parts.json uses Y down.

## Branding

Edit [brand.json](brand.json). The default is the geometric gem, a text identifier in the QR, and a short STM32 family URL on the back. Coordinates below use the top-left corner of the component-side bounding rectangle. X increases to the right and Y increases downwards.

| Side | Reserved area in mm | Artwork limits |
|---|---|---|
| Front | X 55–73, Y 54–72 | Logo centred at 64, 60.5. Custom PNG up to 45 × 45 pixels after sizing, 0.20 mm per pixel, 9 × 9 mm maximum. Name and model fit 16 mm. |
| Back | X 51–77, Y 42–74 | Name and model fit 17.5 mm, tagline 23 mm. QR centred at 64, 65, up to version 2-M including four modules of quiet zone, 16.5 mm square maximum. |
| Back | X 51–77, Y 83–89 | URL 23 mm, revision and year 24 mm. |

Use dark opaque pixels on transparency for logo_png, with the path relative to brand.json. A null value selects the gem. Keep qr_text to 26 ASCII bytes or less for byte mode. Set show_qr to false to omit the code. The script replaces free silk drawing objects anchored within the reserved regions. Keep unrelated markings out of these panels. Run the following in a separate copy of the project with the edited brand file, preserving the original as a sibling folder named Quantz_M1.

```sh
/usr/bin/python3 rebrand.py ../Quantz_M1/quantz_m1.kicad_pcb quantz_m1.kicad_pcb
cp ../Quantz_M1/quantz_m1.kicad_pro .
bash manufacture.sh
python renders.py
cd ../Quantz_M1
/usr/bin/python3 brand_check.py ../variant
```

The final comparison assumes the copy is named variant and that both the front name and rear QR payload changed. The original and variant should have identical copper and different silk plots. The [recorded test](docs/rebrand_test.txt) used FIRE M1 REV E.

## Regeneration

The [core generator](build.py) reads [core geometry](cfg.json), assigns parts by pad, lays out the USB pairs and power stage, and writes library tables. After importing and completing the core route, [wireless.py](wireless.py) translates the core 34 mm right, extends the inner planes, places the radio circuit and routes its connections using the [Rev E outline](rev_e.json). Run generation in a scratch copy. It replaces the layout. The Rev D core routing input is archived as pre.kicad_pcb and quantz.ses. Replay it from the project root with the following command, choosing a new output directory.

```sh
bash rebuild.sh ../replayed-m1
```

Set KICAD_PYTHON to the Python executable with pcbnew and the packages installed. The replay needs KiCad 9.0.2 with its Python bindings, footprints, g++ with C++17, Shapely 2, NumPy, sexpdata, qrcode and Pillow. It compiles the path solver, imports the saved session, finishes the last escapes, pours the guards, generates the schematic and links references before running ERC, DRC, CAM export, pin and BOM checks. For a custom logo copy the PNG to the replay directory before the finish step or use the rebranding procedure above.

To reroute a changed placement, run build.py then prepare.py, then Freerouting 1.9.0 with the generated DSN. This design used the command below. The session importer, edits.py and escapes.json are placement-specific. Recompute the final escape paths for a different session.

```sh
/usr/bin/python3 build.py
/usr/bin/python3 prepare.py
xvfb-run -a java -jar freerouting.jar -de quantz.dsn -do quantz.ses -mp 22 -mt 1 -da
```

Run the following in the replay directory for artwork and readback. The graphics Python environment needs Pillow, NumPy, OpenCV, CairoSVG, ReportLab, Gerbonara and DejaVu Sans. The 3D renderer needs the KiCad STEP libraries with KICAD9_3DMODEL_DIR set to the library root.

```sh
python renders.py
python assembly.py
python sanity.py
python gallery.py
kicad-cli pcb render -w 1450 -h 1370 --rotate 26,0,-19 --zoom 0.68 --perspective --floor --background opaque -o docs/assembled.png quantz_m1.kicad_pcb
```
