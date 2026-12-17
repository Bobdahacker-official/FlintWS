# Quantz C1 Rev A • production data

## Bare PCB

The finished outline is 114 × 96 mm with 3 mm corner radii and a nominal 1.60 mm thickness. Use the routed Edge.Cuts file. The four chassis holes are Ø3.20 mm and the four CM3588 mounts are Ø2.20 mm. J10 and J11 each use one Ø1.10 mm and one Ø1.60 mm locating hole, both nonplated, with ±0.05 mm diameter tolerance per TE drawing 2199230 sheet 3.

The nominal 1.60 mm build uses twelve 35 µm copper layers, ten 105.5 µm FR-4 spacings, a 105 µm centre core and 10 µm solder mask on each face. Use the 12 copper Gerbers in numeric order from front to back. In1, In5 and In10 are ground. In3 distributes switched VIN, In7 distributes 5 V and In8 distributes 3.3 V. F.Cu, In2, In4, In6, In9 and B.Cu carry signals. The smallest track is 0.10 mm. Copper clearance is 0.12 mm minimum, copper to outline 0.25 mm minimum. Use separate plated and nonplated metric Excellon files and IPC-D-356 for electrical test. The two paste layers are in the assembly archive.

Use flat ENIG and resin-filled, planarized, copper-capped through vias to IPC-4761 Type VII. Vias have 0.20 mm holes and 0.40 mm pads. Apply green solder mask and white legend on both sides. Each face has three 1 mm copper fiducials with 2 mm mask openings. Their board coordinates are (3, 11.5), (111, 11.5) and (111, 84.5) mm.

### Impedance review before imaging

Return the proposed dielectric thicknesses, copper weights, material Dk at frequency, etch compensation and impedance coupons for approval. Use 85 Ω differential for PCIe data, 90 Ω USB, 100 Ω HDMI, Ethernet and reference clocks. For each layer extract the actual trace widths, spacing, reference plane and through-via transitions. Include barrel and stub delay when checking skew. Pairs.csv reports summed planar lengths and separate via counts. The traces change spacing and some legs change layers independently. Review those spans in the field solver and return any necessary artwork changes before imaging.

## Assembly

Use Fit-list.csv for populated board references. All-positions.csv includes mixed and through-hole parts. C1-position.csv is the surface-mount subset. KiCad coordinates use the absolute plot origin with Y positive up, on both sides. Subtract 80 mm from PosX and add 150 mm to PosY to match BOM.csv, whose origin is the front-left board corner. Bottom.svg looks into the underside with the front edge down. Match pin 1 to the orange dot on polarized parts before applying feeder rotations. MH1–MH8 and TP1–TP15 are bare board features.

- Use 1% resistors unless marked otherwise. R14 is 5 mΩ with four independent solder lands. Pins 1 and 4 carry load current. Pins 2 and 3 are the voltage taps for U6.
- Use C0G for the pF crystal capacitors, X5R or X7R for supply capacitors and the voltage ratings marked in the parts list. Use at least 10 V for unspecified 5 V rail capacitors and 6.3 V for unspecified lower voltage parts. C27 and C28 are each 100 nF. Fit the exposed pads of U2, U3 and U11 to ground.
- J10 takes TE 1-2199230-4 and J11 takes TE 1-2199230-1. Fit closed-base M2 surface-mount standoffs at MH9 and MH10 with a 2.5 mm seating height and base fitting the Ø5.5 mm lands. Attach a 2280 NVMe drive and an AX210NGW 2230 module after reflow. Fit both antenna leads before installing the bottom cover.
- Fit the CM3588 to CN1–CN4 with the four M2 fixings. Fit a CR1220 in BT1 after reflow. Connect J13 to the XIAO USB-C plug with a USB 2.0 host harness. Pins 1 to 4 are VBUS, D−, D+ and ground. Provide a 56 kΩ pull-up from plug CC to VBUS for a legacy host cable. Do not bridge the XIAO 5 V castellated pin to the carrier.
- J14 is a 5 V fan header in the order GND, 5 V, tach, PWM. Fit a 10 kΩ B3950 NTC to J15. Leave J17 open for normal operation.

## Power fixture

Program U3 via TP1–TP5 before applying the system load. Enable the 5 V discovery profile and a fixed PDO2 at 12 V, 3 A, disable PDO3 and select standalone POWER_OK2 operation. The adapter must advertise a fixed 12 V profile at 3 A or higher. With a 5 V only source the load switch should stay off. On a PDO2 match measure TP5 low, TP7 near 12 V, TP8 at 3.3 V, TP9 at 5 V and TP10 at 1.8 V, relative to TP11. Program U7 through the CM3588 MaskROM interface at J3 and the RP2040 at its USB port following Quantz_C1/Factory/README.md.
