# Quantz M1 · Rev D

STM32H743VIT6 development board, 65 × 96 mm, four layers, 1.6 mm FR-4. Two independent USB full-speed controllers, 10/100 Ethernet, two classic CAN channels, RS-485, microSD, 128 MiB QSPI NOR and 37 expansion pins.

[Board gallery](gallery/README.md) · [Schematic](docs/schematic.pdf) · [Assembly guide](docs/assembly.pdf) · [Design checks](docs/VERIFICATION.md)

![Quantz M1 bare board, front and reverse](docs/Quantz_M1.png)

## Open the design

Open **quantz_m1.kicad_pro** in KiCad 9. The routed layout is **quantz_m1.kicad_pcb**. The file **pre.kicad_pcb** is a routing input only. The project contains its own schematic library, DSJ-14 footprint and a set of simplified VRML models. Standard library paths use the Linux KiCad 9 installation. On other systems adjust the standard entries in fp-lib-table to match the local footprint library.

| Task | Files |
|---|---|
| Inspect the hardware | [Schematic source](quantz_m1.kicad_sch), [PCB](quantz_m1.kicad_pcb), [pin ledger](docs/pinout.csv), [datasheets and AF selections](docs/PIN_SOURCES.md) |
| Review fabrication | [Gerbers, drill files and maps](gerbers/), [stack and process notes](docs/DECISIONS.md), [DRC](docs/drc.txt) |
| Populate the board | [Grouped BOM](docs/bom.csv), [component positions](docs/placement.csv), [raw KiCad positions](docs/kicad_positions.csv), [assembly drawing](docs/assembly.pdf) |
| Explore the layout | [Assembled perspective](docs/assembled.png), [bare front](docs/top.png), [bare reverse](docs/bottom.png), [20 views](gallery/README.md) |

## Default setup

Bridge JP1 and JP2 from pad 1 to pad 2 for USB-C 2 device mode. Leave JP3 open. JP4, JP5 and JP6 select 120 Ω termination at CAN1, CAN2 and RS-485 respectively. Leave them open except at physical bus ends. Supply the board through J1 using a suitable 5 V source. J2 in device mode does not power the board. J8 takes a protected single-cell LiPo with positive on pin 1. See [power and role selection](docs/DECISIONS.md) before switching modes or connecting a cell. Host mode requires a regulated external 5 V at VSYS.

Use J9 with 3.3 V SWD logic, pin 1 SWCLK, 2 GND, 3 SWDIO. TP5 is NRST. Header labels are on the reverse. The assembly drawing shows all reference designators. KiCad coordinates in placement.csv use mm, X right and Y up, so Y is negative below the top edge. The source database parts.json uses Y down.

## Branding

Edit [brand.json](brand.json). The default is the geometric gem, a text identifier in the QR, and a short STM32 family URL on the back. Coordinates below use the component-side origin at the top left. X increases to the right and Y increases downwards.

| Side | Reserved area in mm | Artwork limits |
|---|---|---|
| Front | X 21–39, Y 54–72 | Logo centred at 30, 60.5. Custom PNG up to 45 × 45 pixels after sizing, 0.20 mm per pixel, 9 × 9 mm maximum. Name and model fit 16 mm. |
| Back | X 17–43, Y 42–74 | Name and model fit 17.5 mm, tagline 23 mm. QR centred at 30, 65, up to version 2-M including four modules of quiet zone, 16.5 mm square maximum. |
| Back | X 17–43, Y 83–89 | URL 23 mm, revision and year 24 mm. |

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

The [main generator](build.py) reads [geometry](cfg.json), creates the board, assigns parts by pad, lays out the USB pairs and power stage, and writes project and library tables. Run generation in a scratch copy. It replaces the layout. The exact Rev D route is archived as pre.kicad_pcb and quantz.ses. Replay it from the project root with the following command, choosing a new output directory.

```sh
bash rebuild.sh ../replayed-m1
```

The replay needs KiCad 9.0.2 with its Python bindings, footprints, g++ with C++17, Shapely 2, NumPy, sexpdata, qrcode and Pillow. It compiles the path solver, imports the saved session, finishes the last escapes, pours the guards, generates the schematic and links references before running ERC, DRC, CAM export, pin and BOM checks. For a custom logo copy the PNG to the replay directory before the finish step or use the rebranding procedure above.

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
kicad-cli pcb render -w 1700 -h 1750 --quality high --rotate 26,0,-19 --zoom 0.745 --perspective --floor --background opaque -o docs/assembled.png quantz_m1.kicad_pcb
```
