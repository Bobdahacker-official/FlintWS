# Quantz C1 Rev A2 • production data

## Bare PCB

The finished outline is 114 × 96 mm with 3 mm corner radii and a nominal 1.60 mm thickness. Use the routed Edge.Cuts file. The four chassis holes are Ø3.20 mm and the four CM3588 mounts are Ø2.20 mm. J10 and J11 each use one Ø1.10 mm and one Ø1.60 mm locating hole, both nonplated, with ±0.05 mm diameter tolerance per TE drawing 2199230 sheet 3.

Use all 16 copper files in Stackup.csv order, F.Cu to B.Cu. The build uses 35 µm outer and 18 µm inner copper, 10 µm mask per side, 80 µm outer dielectrics, twelve 86 µm internal dielectrics and a 66 µm centre core. Specify low-loss laminate with design Dk 3.4 and loss tangent 0.005. Keep the finished thickness at 1.60 mm. In1, In5, In10, In12 and In14 are ground planes. In3 distributes VIN, In7 distributes 5 V and In8 distributes 3.3 V. Keep all planes continuous under high-speed routes.

The minimum trace is 0.078 mm. Minimum copper spacing is 0.12 mm and copper-to-outline clearance is 0.25 mm. Use the separate plated and nonplated Excellon files and IPC-D-356 for electrical test. The assembly archive contains the paste layers.

Use flat ENIG and resin-filled, planarized, copper-capped through vias to IPC-4761 Type VII. Vias have 0.20 mm holes and 0.40 mm pads. Apply green solder mask and white legend on both sides. Each face has three 1 mm copper fiducials with 2 mm mask openings. Their board coordinates are (3, 11.5), (111, 11.5) and (111, 84.5) mm.

### Controlled impedance and first article

Use the following differential coupon geometries on In2, In4, In6, In9, In11 and In13. Each signal foil sits between two reference planes with 86 µm dielectric on both sides.

| Interface | Differential impedance | Finished width | Edge gap at 250 µm pitch |
|---|---:|---:|---:|
| PCIe data | 85 Ω | 100 µm | 150 µm |
| USB | 90 Ω | 92 µm | 158 µm |
| HDMI, Ethernet and PCIe reference clocks | 100 Ω | 78 µm | 172 µm |

Use the actual laminate, copper profile and mask in the production solver. Return proposed stack or etch changes before imaging. Include panel coupons and TDR traces for each geometry. Require ±10% of the nominal differential impedance. Keep orientation, pin 1 marks, copper clearances and pair lengths intact when compensating etch. Impedance.csv gives cross-section calculations at 250 and 500 µm centre spacing. Pairs.csv separately records planar length and connected via depth. J3 has a short crossover from the mirrored USB 2.0 contacts, with both main runs on In13.

Before volume assembly, review first-article cross sections for via fill, cap planarity, plating and registration. Test each USB-C orientation, enumerate NVMe at Gen3 x4, exercise the radio and Bluetooth together, drive both HDMI ports and run sustained bidirectional Ethernet and USB transfers. Record link speeds, retraining and error counters under simultaneous load.

## Assembly

Use Fit-list.csv for populated board references. All-positions.csv includes mixed and through-hole parts. C1-position.csv is the surface-mount subset. KiCad coordinates use the absolute plot origin with Y positive up, on both sides. Subtract 80 mm from PosX and add 150 mm to PosY to match BOM.csv, whose origin is the front-left board corner. Bottom.svg looks into the underside with the front edge down. Match pin 1 to the orange dot on polarized parts before applying feeder rotations. MH1–MH8 and TP1–TP15 are bare board features.

- Use 1% resistors unless marked otherwise. R14 is 5 mΩ with four independent solder lands. Pins 1 and 4 carry load current. Pins 2 and 3 are the voltage taps for U6.
- Use C0G for the pF crystal capacitors, X5R or X7R for supply capacitors and the voltage ratings marked in the parts list. Use at least 10 V for unspecified 5 V rail capacitors and 6.3 V for unspecified lower voltage parts. C27 and C28 are each 100 nF. Fit the exposed pads of U2, U3 and U11 to ground.
- J10 takes TE 1-2199230-4 and J11 takes TE 1-2199230-1. Fit closed-base M2 surface-mount standoffs at MH9 and MH10 with a 2.5 mm seating height and base fitting the Ø5.5 mm lands. Attach a 2280 NVMe drive and an AX210NGW 2230 module after reflow. Fit both antenna leads before installing the bottom cover.
- Fit the CM3588 to CN1–CN4 with the four M2 fixings. Fit a CR1220 in BT1 after reflow. Connect J13 to the XIAO USB-C plug with a USB 2.0 host harness. Pins 1 to 4 are VBUS, D−, D+ and ground. Provide a 56 kΩ pull-up from plug CC to VBUS for a legacy host cable. Do not bridge the XIAO 5 V castellated pin to the carrier.
- J14 is a 5 V fan header in the order GND, 5 V, tach, PWM. Fit a 10 kΩ B3950 NTC to J15. Leave J17 open for normal operation.

## Power fixture

Program U3 via TP1–TP5 before applying the system load. Enable the 5 V discovery profile and a fixed PDO2 at 12 V, 3 A, disable PDO3 and select standalone POWER_OK2 operation. The adapter must advertise a fixed 12 V profile at 3 A or higher. With a 5 V only source the load switch should stay off. On a PDO2 match measure TP5 low, TP7 near 12 V, TP8 at 3.3 V, TP9 at 5 V and TP10 at 1.8 V, relative to TP11. Program U7 through the CM3588 MaskROM interface at J3 and the RP2040 at its USB port following Quantz_C1/Factory/README.md.
