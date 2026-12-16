# Quantz M1 Rev F · Factory build and programming

[PCB fabrication](../gerbers/) · [BOM](../docs/bom.csv) · [Placement](../docs/placement.csv) · [Assembly extras](../docs/assembly_extras.csv) · [Assembly drawing](../docs/assembly.pdf) · [Schematic](../docs/schematic.pdf) · [Firmware](../firmware/) · [Enclosure](../Case/)

Build one first article and record the acceptance results below before releasing a batch. Supply the entire Rev F package to the assembler. The radio rework, jumpers, firmware and serial label are separate operations from automated placement.

## 1. Fabricate and inspect

- Order 99 × 96 mm, four layers, 1.6 mm FR-4, ENIG, black mask and white silk. Follow the [stack notes](../docs/DECISIONS.md) and confirm the USB differential impedance with the fabricator. Use the PTH and NPTH drills separately.
- Fill, planarize and copper-cap eight exposed-pad vias. U2 pad 25 and U6 pad 15 have two each. U12 pad 17 has four. Inspect the QFN thermal pads and both NAND land arrays by X-ray.
- Use the top-side placement file in mm, with negative Y below the top edge. Solder both USB shell tabs and signal contacts. Bridge JP1 and JP2 each from 1 to 2. Check isolation to pad 3. Leave JP3 open. Leave JP4–JP6 open except for requested bus-end termination.
- Check polarity and shorts at J1, J8, J11, TP1 (3V3), TP3 (VSYS), TP8 (RF_3V3) and pad 14 of A1. Do not supply external 5 V to VSYS.

## 2. Prepare the radio before fitting A1

**Remove only the battery charger marked U1 on the Seeed module. Keep the Quantz main-board U1, the STM32H743, installed.** Match the supplied XIAO ESP32C3 to the [Seeed schematic](https://files.seeedstudio.com/wiki/XIAO_WiFi/Resources/Seeeduino-XIAO-ESP32C3-SCH.pdf) before rework. Resolve any differing module layout or part numbering before connecting power.

1. With all sources removed, depopulate the module charger. Inspect the pads for bridges. Keep the XIAO's local Q1, D1, F1 and U2. Isolate its 5 V pad 14 from all carrier power nets.
2. Solder an insulated 26 AWG lead to the XIAO underside BAT+ contact before mounting. Fit two 1×7 strips at 15.24 mm row spacing. Face USB3 left. Route the wire clear of the module contacts and secure it to TP12 (switched VSYS). Pad 13 supplies common ground. Never fit a second main cell to the XIAO.
3. Check continuity from TP12 to BAT+ and pad 13 to ground. With USB3 alone, check for backfeed to TP12 and J1 before attaching a pack. Attach the external antenna before enabling the radio. Route it out the left opening.

## 3. Load both processors

Use a single ST-Link with STM32CubeProgrammer CLI on PATH, a data cable for each processor and a 4 MiB XIAO ESP32-C3 with chip revision 3 or later. Leave the main pack and J2 disconnected. Attach the insulated 3 V CR2032 to J11 with pin 1 positive. Connect ST-Link at J9 (1 SWCLK, 2 GND, 3 SWDIO), TP1 for 3.3 V target sense and TP5 for NRST. Do not power the target from the probe.

Supply current-limited 5 V through J1. **Hold SW4 down with the fixture from power-up until the first programmed J1 console enumerates.** Blank flash cannot assert the PE15 hold signal. Check 3V3 and connect USB3. If ROM download mode is needed, hold XIAO BOOT, tap XIAO RESET and release BOOT.

From the extracted Quantz_M1 directory run the following. Substitute the actual radio serial port for /dev/ttyACM1. The bare `program.py` command checks the release without writing hardware. The factory command replaces both processors' flash contents.

```sh
cd firmware
python -m pip install -r requirements.txt
python program.py
python program.py --factory /dev/ttyACM1
```

The script checks both links, writes and verifies [xiao-c3-factory.bin](../firmware/images/xiao-c3-factory.bin) at 0x0, erases STM32 flash and writes [quantz-f.bin](../firmware/images/quantz-f.bin) at 0x08000000. It verifies and resets the STM32. Release SW4 when J1 appears. Reject failed readbacks. Keep the [image hashes](../firmware/images/SHA256SUMS) with the work order.

## 4. Provision each unit

Synchronize the fixture host clock to UTC. Substitute J1 for /dev/ttyACM0 and use one persistent shared registry across all stations. Run from the same firmware directory.

```sh
python provision.py /dev/ttyACM0 /path/to/shared/registry
```

The script checks the FreeRTOS version, radio response, BLE toggle and Wi-Fi scan. It reads the 96-bit STM32 UID, sets and reads UTC, requires at least 8,000,000,000 bytes of onboard storage and checks the confirmed application. A new `QMF-<24 hex digits>` directory contains `record.json` and `label.svg`. An existing serial stops issuance. For a reprint, use its original record. Print at 100% (48 × 19 mm), scan the label and compare the entire value with `id` on J1. Place the label on the underside clear of screw pockets and ports. The PCB artwork QR identifies only the design revision.

## 5. Acceptance and pilot tests

| Test | Release criterion |
|---|---|
| J1 and J2 together | Confirm the correct blank J2 disk by UID and capacity. Create one FAT32 volume on that disk only. Write and read back test data, compare hashes and safely eject while J1 remains responsive. On the pilot, cover both sides of the chip boundary with a full-volume write/read test. |
| Setup and radio | Use `setup` on J1, join the temporary hotspot from a phone, connect to a test access point, check DNS and exchange BLE data. Remove test credentials with `forget` and close setup. |
| Battery and source handover | Use a protected 1S 4.2 V LiPo at J8 with pin 1 positive. Require pack-level thermal, overcharge, undervoltage and short-circuit protection. Check rail droop, current direction, charge current, temperature and sustained Wi-Fi/BLE during J1 and USB3 changes. USB3 can keep A1 running independently. |
| Low voltage and power button | Use a battery simulator with J1 and USB3 removed to check cutoff near 3.08 V on PATH. Confirm no reset loop, no backfeed and reliable restart. Confirm shutdown refuses mounted J2, then eject and hold SW4 for 1.5 s and release. |
| Clock | With J11 attached remove both USB supplies and J8. Restart after ten minutes and compare `clock` with UTC. |
| Updates | Use the [USB update procedure](../firmware/). On a fixture, interrupt an inactive-slot transfer and test a deliberately non-confirming trial on each processor. Record the previous slot returning and a normal update succeeding. |
| Final assembly | Test adjacent cables in both orientations, microSD travel, all buttons, LED visibility, battery leads and antenna routing. Check debug access and case closure before tightening six screws. |

Use assigned USB vendor and product IDs for production. The pilot images use development IDs. Archive the approved hashes, serialized records and measured first-article results together.
