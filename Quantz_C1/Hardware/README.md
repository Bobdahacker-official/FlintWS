# C1 carrier engineering notes

**[Hardware gallery](../Hardware/gallery/)** · [Detailed GLB](../Studio/C1-detail.glb)

[System schematic](C1.pdf) · [KiCad source](C1.kicad_sch) · [Floorplan](C1-floorplan.kicad_pcb) · [Component selection](parts.csv) · [Socket map](contacts.csv) · [Expansion header](gpio.csv)

![C1 carrier and underside](Plan.svg)

The board measures 114 × 96 × 1.6 mm. Four Ø3.2 mm holes sit 5 mm from the corners. The front carries two stacked USB pairs, USB-C data and microSD. The rear has the dedicated PD input, two full-size HDMI outputs on 25 mm centres and 2.5 Gb Ethernet. The right edge has power, reset, MaskROM and recovery switches. J9 pin 1 is at the rear. Check the GPIO table before attaching a HAT. The pin multiplexers differ from Broadcom's.

## Electrical scope

CN1–CN4 represent all 400 physical contacts and J9 represents physical header positions. X blocks describe functional boundaries with logical terminal numbers. The KiCad PCB contains the outline, real header and mounting holes with component allocations on F.Fab and B.Fab. Nine common header rail connections remain open in the layout. The PDF is a system interconnect. Completing fabrication requires physical connector footprints, passives, converters, protection, impedance and length rules, placement and routed copper. Do not generate fabrication orders from this layout.

The standard CM3588 carries the full RK3588, LPDDR4X, RTC, Ethernet controller and optional eMMC. It keeps the DDR bus and PMIC sequencing on the vendor module. Fit the 8 GB / 64 GB configuration by default. Options include the 4 GB module and a diskless module for NVMe boot. The two eMMC configurations share the carrier. Refer to [FriendlyElec pinout](https://wiki.friendlyelec.com/wiki/images/3/37/CM3588_Pinout_Interfaces.pdf), [module schematic](https://wiki.friendlyelec.com/wiki/images/0/00/CM3588_2309_SCH.PDF) and [reference carrier](https://wiki.friendlyelec.com/wiki/images/1/15/CM3588_NAS_SDK_2309_SCH.PDF).

| Signal group | Connection and constraints |
|---|---|
| NVMe | CN3 lanes 0–3 route together to J10. Use one 100 MHz PCIe source for both PHY reference inputs and the drive. Match the clock termination to the selected driver. CM transmit coupling is onboard. Review endpoint capacitors before fitting any extra on CM receive paths. |
| WLAN and Bluetooth | [AX210](https://www.intel.com/content/www/us/en/products/sku/204836/intel-wifi-6e-ax210-gig/specifications.html) on combo PHY 1 with GPIO4_B4 reset. USB hub port 3 carries Bluetooth. Keep antennas in the plastic ends away from fins, SSD and cables. |
| USB | USB3 A top uses Type-C1 host lane 1 and its own D pair. Lower uses combo PHY 2 with HOST1. HOST0 feeds the hub. Type-C0 handles DRD, including MaskROM data. Isolate service VBUS from J5. Level-shift GPIO1_D2 from 1.8 V. |
| Video | TX0 and TX1 with ESD, HPD, 5 V current limit and bidirectional DDC translation per NAS sheets 6–7. HDMI RX is disabled. |
| RTC and power | VBAT_RTC on CN3.100. No charge current to the primary cell. Power switch pulls PWRON_L low. Leave VDC_MODE floating for power restoration. A protected input feeds a regulated 12 V rail. Run the shunt between VPRE and VIN ahead of **all** 12 V loads. Gate downstream rails using PMIC_EXT_EN_OUT with correct translation. |
| SPI | CN1 79,81,83,85,89,93 supply D0–3, CLK, CS0. Use a dedicated sequenced 1.8 V regulator and verify the module's FSPI boot straps. Do not feed 3.3 V into this bank. |

Start with eight layers. Use continuous ground references for every pair and get the final stack from the fabricator. Target 85 Ω differential PCIe, 90 Ω USB, 100 Ω Ethernet and HDMI. Derive skew budgets from the selected parts, vias and package delays. Check reduced and full channel margins with the 100-pin interposer included.

## Management circuit

Connect the XIAO via its own USB connector to self-powered hub port 4. Keep the supervisor supply alive across a host reset and suppress VBUS backfeed. Do not parallel an external programmer with hub power.

| XIAO | Board wiring |
|---|---|
| D0 | 10 kΩ pull-up to MCU 3.3 V, NTC to ground and 100 nF filtering |
| D1 | 100 Ω gate resistor to Q1, 100 kΩ gate pulldown. Open drain to fan PWM. A released line selects full speed. |
| D2 | Same gate network to Q2. Open drain to 1.8 V RESET_L, with no pull-up to 3.3 V. |
| D3 | Open-collector tach with 10 kΩ pull-up to MCU 3.3 V. Level-shift fans with an internal 5 V pull-up. |
| D4, D5 | INA226 SDA, SCL with 4.7 kΩ pull-ups to MCU 3.3 V. A0 and A1 low. |
| D6 | Auxiliary 3.3 V PWM output through 330 Ω to the accessory connector |
| D7 | Service strap to ground, sampled at reset |
| D8–D10 | Reserved for user SPI on the accessory connector |

The [mechanical script](mechanical.py) generates STEP and GLB assemblies from [layout.py](layout.py). The 120 × 102 × 44 mm shell has a removable lower drive hatch, GPIO opening, engraved logo and fan mounting holes. The heatsink is a separate aluminium part. Check the actual SoC centre, thermal pad compression, connector models, underside parts, fastening inserts, fan and wiring before tooling. The geometry uses envelopes for those components.
