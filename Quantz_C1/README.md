# Quantz C1 · Rev A2

**[KiCad ZIP](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Hardware/Quantz-C1-KiCad.zip)** · [Offline 3D viewer](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Studio/Quantz-C1-Studio.html?download=1) · **[Hardware gallery](Hardware/gallery/)** · [Detailed GLB](Studio/C1-detail.glb)

An eight-core RK3588 carrier for sustained Linux workloads. The default configuration pairs an 8 GB CM3588 with 64 GB eMMC, a four-lane NVMe socket, 2.5 Gb Ethernet and AX210 wireless. The 4 GB module uses the same carrier.

[![Quantz C1 bare carrier](Hardware/gallery/bare-photo.webp)](Hardware/gallery/)

[Mechanical plan](Hardware/Plan.svg)

**[Carrier schematic](Hardware/C1.pdf)** · [Electrical design](Hardware/) · [Bare assembly](Hardware/Bare.step) · [Case](Case/) · [Full assembly](Full/) · [OS](OS/) · [Supervisor](Firmware/) · [Bring-up and recovery](Factory/)

## What is here

- **Multicore control.** Four Cortex-A76 and four Cortex-A55 cores across three CPU frequency policies. The default Adaptive profile uses schedutil and keeps the full frequency range available on all eight cores. Multicore requests performance mode. Balanced and Quiet reduce frequency ceilings. The dashboard reports input power and energy across valid readings. [Compare energy per job](Factory/#comparing-m1-and-c1-energy) with timestamped meter data.
- **I/O.** The Linux device tree assigns all Gen3 lanes to one M.2 2280 drive, with separate links for WLAN and Ethernet. The carrier design includes two USB 3 Type-A, two USB 2 Type-A, USB-C data, independent USB-C PD power, dual full-size HDMI, microSD, Bluetooth, a battery-backed RTC and a 40-pin header.
- **Cooling and maintenance.** The RP2040 handles fan PWM, tach, thermistor, current sensing, an auxiliary PWM channel and one-shot host recovery. The removable drive hatch opens from below.
- **Debian integration.** Includes the board controller, phone setup and HTTPS dashboard, signed A/B update configuration, power button handling, SSD migration tool, Docker action and image builder.

## Board files

Open [C1.kicad_pro](Hardware/C1.kicad_pro) in KiCad 9. The [16-layer PCB](Hardware/C1.kicad_pcb) and [component schematic](Hardware/C1.kicad_sch) use the same 195 references. [Review every pin](Hardware/PinReview.csv), [trace a net](Hardware/Netlist.csv) or open the [fabrication and assembly files](Hardware/README.md). The [socket map](Hardware/contacts.csv) covers all 400 module contacts. The [pair table](Hardware/Pairs.csv) lists copper lengths, vias and routing layers by signal.

## Reproduce the checks

From this directory, use Python 3 with pyserial and Playwright, Chromium, KiCad 9, cpp, device-tree-compiler and u-boot-tools. For a local Chromium binary set CHROMIUM to its executable. The first run fetches the [Linux v7.1 device tree inputs](https://github.com/torvalds/linux/blob/v7.1/arch/arm64/boot/dts/rockchip/rk3588-friendlyelec-cm3588-nas.dts).

```sh
CHROMIUM=/usr/bin/chromium Tests/verify.sh
python3 Tests/sustain.py --seconds 10 --output .build/smoke.json
```

See the [carrier build instructions](Hardware/#rebuilding-the-project) for the PCB, schematic and manufacturing data. Run `python3 Hardware/plan.py` to redraw the mechanical plan. CadQuery 2.7 generates STEP and GLB assemblies with `python3 Hardware/mechanical.py`.
