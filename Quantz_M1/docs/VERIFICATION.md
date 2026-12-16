# Quantz M1 Rev E · Design checks

[KiCad 9 project](../quantz_m1.kicad_pro) · [Design decisions](DECISIONS.md) · [Pin sources](PIN_SOURCES.md)

## Saved design

| Measurement | Result | Evidence |
|---|---|---|
| Outline and mounting | 99 × 96 mm, 2 mm chamfers, six grounded plated 2.2 mm holes, centres 4 mm from the nearest edge | [Geometry](geometry.txt) |
| Layer stack | F.Cu signal, In1 ground, In2 3V3, B.Cu signal, nominal 1.60 mm | [Stack and via treatment](DECISIONS.md) |
| Routing | 139 connected nets, 1,541 straight segments, 308 through vias | [Connectivity](netlist_diff.txt) · [Net lengths](net_lengths.csv) |
| KiCad DRC | 0 errors, 0 warnings, 0 unconnected pads, 0 footprint errors | [Full DRC](drc.txt) |
| KiCad ERC | 0 errors and 0 warnings | [ERC](erc.txt) |
| Netlist comparison | All 163 references and 608 logical terminals agree, including 25 intentional no-connects | [Comparison](netlist_diff.txt) · [Script](../compare.py) |
| Pin use | 45 core pins and 37 header pins, including 3 shared radio signals | [Pin ledger](pinout.csv) · [Mux audit](../pinout.py) |
| Assembly | 57 groups, 137 placements, 129 SMT and 8 through-hole | [BOM](bom.csv) · [Placement](placement.csv) |

KiCad 9.0.2 was run with all track errors and schematic parity enabled. The project contains no DRC exclusions. The schematic uses generated passive terminal blocks, so ERC covers connectivity and sheet structure with limited electrical-type checking. The PCB and schematic share the same source data. Their agreement tests consistency. The [datasheet review](PIN_SOURCES.md) addresses component pin assignments separately.

[Production export](../production.py) checks each populated reference, value, footprint, XY coordinate and manufacturer field against the KiCad position file. The raw position export includes three fiducials. Six mounting holes, eleven test pads, six solder links and those three fiducials account for the 26 board-only footprints. USB connector shells require through-hole soldering in addition to the surface contacts.

## Independent CAM readback

[Gerbonara](../sanity.py) loaded 11 plots and two separate Excellon drill files. The [readback log](cam_readback.txt) reports 409 plated and 15 non-plated drill objects. G90 appears after the end of the header in each KiCad drill export. The parser issued two syntax notices and read both files. Bottom paste is empty by design. All four images below were generated from the exported Gerbers in top-view registration, so the back is not mirrored here.

| Outer top | Ground plane | 3V3 plane | Outer bottom |
|---|---|---|---|
| ![F.Cu](gerber_top.png) | ![In1.Cu](gerber_inner_1.png) | ![In2.Cu](gerber_inner_2.png) | ![B.Cu](gerber_bottom.png) |

The [gallery](../gallery/README.md) shows edge access, mounting rings and silkscreen. The [assembly map](assembly.pdf) identifies the parts whose reference labels are hidden on the board.

## Branding and regeneration

OpenCV decoded [QUANTZ M1 REV E](qr_decode.txt) from the rendered back. A separate export using FIRE, REV E and the payload FIRE M1 REV E decoded the new text. [Comparison hashes](rebrand_test.txt) cover all eleven plots after removing KiCad creation timestamps. Both silk plots changed. Copper, mask, paste and outline matched, as did the DRC reports after timestamp removal. [Comparison script](../brand_check.py).

A clean [replay](../rebuild.sh) of the saved routing session regenerated the assembly and board exports and returned the same counts and zero rule violations. The [replay report](replay.txt) includes its terminal comparison. The routed numbers describe a CAD prototype. The electrical measurements needed to qualify USB, RMII, storage and power under load are in [engineering decisions](DECISIONS.md).


## Firmware and enclosure

The STM32 build uses Arm GCC 14.2.1, FreeRTOS V11.2.0 and TinyUSB 0.18.0. The Intel HEX round trip matched the binary. The release check reads the initial stack pointer and six exception and peripheral vectors. The radio image includes the upstream ESP32-C3 bootloader, application and a 2 MiB LittleFS volume. MicroPython v1.27.0 mpy-cross compiled the service. Remounting the generated image returned the packaged source byte for byte. [Factory load and serial probe](../firmware/README.md)

The [STEP check](../Full/assemble.py) places the component side at Z=0. Model extents along Z run from −3.505 to 13.515 mm. The tray test covered 20 underside solids and the lid test covered 278 solids. Neither Boolean intersection exceeded 0.00001 mm³. The six mounting centres come from parts.json. [Case](../Case/) · [Full assembly](../Full/)
