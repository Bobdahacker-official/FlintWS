# Quantz C1 · Rev A

**[Hardware gallery](Hardware/gallery/)** · [Detailed GLB](Studio/C1-detail.glb)

An eight-core RK3588 carrier for sustained Linux workloads. The default configuration pairs an 8 GB CM3588 with 64 GB eMMC, a four-lane NVMe socket, 2.5 Gb Ethernet and AX210 wireless. The 4 GB module uses the same carrier.

[![Quantz C1 bare carrier](Hardware/gallery/bare-photo.webp)](Hardware/gallery/)

[Mechanical plan](Hardware/Plan.svg)

**[System schematic](Hardware/C1.pdf)** · [Electrical design](Hardware/) · [Bare assembly](Hardware/Bare.step) · [Case](Case/) · [Full assembly](Full/) · [OS](OS/) · [Supervisor](Firmware/) · [Bring-up and recovery](Factory/)

## What is here

- **Multicore control.** Four Cortex-A76 and four Cortex-A55 cores across three CPU frequency policies. The default profile requests performance mode within kernel limits. Balanced and quiet modes reduce ceilings. Input power and temperature feed the runtime controller.
- **I/O.** The Linux device tree assigns all Gen3 lanes to one M.2 2280 drive, with separate links for WLAN and Ethernet. The carrier design includes two USB 3 Type-A, two USB 2 Type-A, USB-C data, independent USB-C PD power, dual full-size HDMI, microSD, Bluetooth, a battery-backed RTC and a 40-pin header.
- **Cooling and maintenance.** The RP2040 handles fan PWM, tach, thermistor, current sensing, an auxiliary PWM channel and one-shot host recovery. The removable drive hatch opens from below.
- **Debian integration.** Includes the board controller, phone setup and HTTPS dashboard, signed A/B update configuration, power button handling, SSD migration tool, Docker action and image builder.

## Development status

The carrier is at the interface and placement stage. The component-level circuits, routed PCB, signal-integrity review, bootloader integration and board measurements are outstanding. The assembly models show reserved volumes. The compiled DTB and boot script are included. Building the complete system image requires an arm64 root filesystem, kernel and signing material as described in the [factory guide](Factory/).

## Reproduce the checks

From this directory, use Python 3 with pyserial and Playwright, Chromium, KiCad 9, cpp, device-tree-compiler and u-boot-tools. For a local Chromium binary set CHROMIUM to its executable. The first run fetches the [Linux v7.1 device tree inputs](https://github.com/torvalds/linux/blob/v7.1/arch/arm64/boot/dts/rockchip/rk3588-friendlyelec-cm3588-nas.dts).

```sh
CHROMIUM=/usr/bin/chromium Tests/verify.sh
python3 Tests/sustain.py --seconds 10 --output .build/smoke.json
```

Regenerate the board floorplan with `/usr/bin/python3 Hardware/floorplan.py` using the KiCad 9 Python bindings and Debian footprint libraries. Run `python3 Hardware/plan.py` to redraw the map. CadQuery 2.7 generates the STEP and GLB models with `python3 Hardware/mechanical.py`. Re-export the schematic with `kicad-cli sch export pdf -o Hardware/C1.pdf Hardware/C1.kicad_sch`.
