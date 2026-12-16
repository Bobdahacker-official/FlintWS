# Quantz M1 · Rev F

![Populated board with XIAO ESP32-C3 at the left](docs/assembled.png)

[Case only](Case/) · [Complete assembly](Full/) · [Firmware](firmware/) · [Factory programming](Manufacturing/) · [Download ZIP](Quantz_M1.zip) · [Gallery](gallery/) · [Design checks](docs/VERIFICATION.md)

The 99 × 96 mm four-layer board pairs an STM32H743VIT6 running FreeRTOS with a Seeed XIAO ESP32C3 for 2.4 GHz Wi-Fi and Bluetooth LE. Two onboard SD NAND devices form a single USB drive with a combined manufacturer rating of 14,764 MB before formatting. A separate microSD socket and 128 MiB QSPI NOR remain available for application firmware. The board also carries 10/100 Ethernet, two classic CAN channels and RS-485.

## Ports and startup

| Connector | Function |
|---|---|
| J1, upper edge | 5 V input, FreeRTOS serial console and STM32 application updates |
| J2, 16.5 mm from J1 | USB mass storage for onboard NAND. Eject at the host before shutdown. |
| USB3 on A1, left edge | ESP32-C3 serial/JTAG, radio updates and recovery |
| J8 | Protected 1S LiPo for the board and radio |
| J11 | Insulated 3 V backup cell for the DS3231M real-time clock |

**Build the radio according to the [factory guide](Manufacturing/).** The modified module accepts power through a wire from TP12 and switches to USB3 automatically. Keep A1 pad 14 isolated. The two battery connectors serve different cells.

Press SW4 to start. Open J1 at 115200 baud and send `setup` to get the temporary hotspot password and dashboard URL. Use `storage`, `clock`, `id` and `slot` to inspect the unit. After ejecting J2, hold SW4 for 1.5 seconds and release to shut down. The [firmware guide](firmware/) covers both USB update paths and automatic trial recovery.

[Electrical decisions](docs/DECISIONS.md) · [Pin assignments](docs/PIN_SOURCES.md)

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

Bridge JP1 and JP2 from pad 1 to pad 2 for USB-C 2 device mode. Leave JP3 open. JP4, JP5 and JP6 select 120 Ω termination at CAN1, CAN2 and RS-485 respectively. Leave them open except at physical bus ends. Supply the board through J1 using a suitable 5 V source. J2 in device mode does not power the board. J8 takes a protected single-cell LiPo with positive on pin 1. See [power and role selection](docs/DECISIONS.md) before connecting a cell. Use J2 as a device. Do not feed 5 V into VSYS.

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

The final comparison assumes the copy is named variant and that both the front name and rear QR payload changed. The original and variant should have identical copper and different silk plots.

## Regeneration

The [core generator](build.py) reads [core geometry](cfg.json), assigns parts by pad, lays out the USB pairs and power stage, and writes library tables. After importing and completing the core route, [wireless.py](wireless.py) translates the core 34 mm right, extends the inner planes, places the radio circuit and routes its connections using the [Rev F outline](rev_f.json) and [Rev F placement and routing](rev_f.py). Run generation in a scratch copy. It replaces the layout. The Rev D core routing input is archived as pre.kicad_pcb and quantz.ses. Replay it from the project root with the following command, choosing a new output directory.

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
