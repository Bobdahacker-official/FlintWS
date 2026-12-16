# Quantz M1 Rev F · Design checks

[KiCad 9 project](../quantz_m1.kicad_pro) · [Design decisions](DECISIONS.md) · [Pin sources](PIN_SOURCES.md)

## Saved design

| Measurement | Result | Evidence |
|---|---|---|
| Outline and mounting | 99 × 96 mm, 2 mm chamfers, six grounded plated 2.2 mm holes, centres 4 mm from the nearest edge | [Geometry](geometry.txt) |
| Layer stack | F.Cu signal, In1 ground, In2 3V3, B.Cu signal, nominal 1.60 mm | [Stack and via treatment](DECISIONS.md) |
| Routing | 146 connected nets, 1,750 straight segments, 374 through vias | [Connectivity](netlist_diff.txt) · [Net lengths](net_lengths.csv) |
| KiCad DRC | 0 errors, 0 warnings, 0 unconnected pads, 0 footprint errors | [Full DRC](drc.txt) |
| KiCad ERC | 0 errors and 0 warnings | [ERC](erc.txt) |
| Netlist comparison | All 194 references and 703 logical terminals agree, including 36 intentional no-connects | [Comparison](netlist_diff.txt) · [Script](../compare.py) |
| Pin use | 45 core pins and 37 header pins, including 12 shared signals for radio, power, storage and clock | [Pin ledger](pinout.csv) · [Mux audit](../pinout.py) |
| Assembly | 64 groups, 167 placements, 159 SMT and 8 through-hole | [BOM](bom.csv) · [Placement](placement.csv) |

KiCad 9.0.2 was run with all track errors and schematic parity enabled. The project contains no DRC exclusions. The schematic uses generated passive terminal blocks, so ERC covers connectivity and sheet structure with limited electrical-type checking. The PCB and schematic share the same source data. Their agreement tests consistency. The [datasheet review](PIN_SOURCES.md) addresses component pin assignments separately.

[Production export](../production.py) checks each populated reference, value, footprint, XY coordinate and manufacturer field against the KiCad position file. The raw position export includes three fiducials. Six mounting holes, twelve test pads, six solder links and those three fiducials account for the 27 board-only footprints. USB connector shells require through-hole soldering in addition to the surface contacts.

## Independent CAM readback

[Gerbonara](../sanity.py) loaded 11 plots and two separate Excellon drill files. The [readback log](cam_readback.txt) reports 475 plated and 15 non-plated drill objects. G90 appears after the end of the header in each KiCad drill export. The parser issued two syntax notices and read both files. Bottom paste is empty by design. All four images below were generated from the exported Gerbers in top-view registration, so the back is not mirrored here.

| Outer top | Ground plane | 3V3 plane | Outer bottom |
|---|---|---|---|
| ![F.Cu](gerber_top.png) | ![In1.Cu](gerber_inner_1.png) | ![In2.Cu](gerber_inner_2.png) | ![B.Cu](gerber_bottom.png) |

The [gallery](../gallery/README.md) shows edge access, mounting rings and silkscreen. The [assembly map](assembly.pdf) identifies the parts whose reference labels are hidden on the board.

## Identity and enclosure

OpenCV decoded [QUANTZ M1 REV F](qr_decode.txt) from the back artwork. This identifies the design revision. [Provisioning](../Manufacturing/) generates a separate QR from each STM32 UID.

The [STEP check](../Full/assemble.py) found zero intersections in 20 tray and 309 lid solid comparisons. Use the pilot assembly to check the actual cable boots, antenna lead, power wire, button travel and battery connectors. [Case](../Case/) · [Full assembly](../Full/)

## Firmware checks

Arm GCC 14.2.1 built both STM32 application slots and the bootloader. The [release checker](../firmware/program.py) checks hashes, image composition, slot vectors including both USB interrupts, and ESP32-C3 image headers. The radio packer remounted the 2 MiB LittleFS partition and compared its contents. Four simulated radio tests covered the service. A Chromium run at 390 pixels wide exercised joining, Bluetooth controls and forgetting a network with simulated responses.

The [first-article procedure](../Manufacturing/) covers the bench measurements, dual USB transfers, wireless range, clock retention and recovery tests needed before a batch.
