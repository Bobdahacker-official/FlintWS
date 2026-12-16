# Rev E engineering decisions

## Mechanical layout

The 99 × 96 mm outline retains the 65 × 96 mm controller section and leaves room for the RJ45 shell, twin USB-C openings, field wiring, battery lead, microSD ejection, two rows of 24 header pins and 4 mm mounting offsets. Each corner has a 2 mm chamfer. All components mount from the top. The battery cable exits left, the three terminal blocks and card face the lower edge, and the debug connector mates vertically near the lower right. The SWD connector has no VTref. A probe that needs VTref can use TP1.

The target stack uses white silk over black mask and ENIG pads. Outer copper is 35 µm and inner copper 17.5 µm. The FR-4 dielectric sequence is 0.110 / 1.255 / 0.110 mm, with nominal 10 µm mask per face. In1 is solid ground, In2 is 3V3. Local ground pours guard the two crystals. Vias are 0.50 / 0.30 mm. Request filled, planarized, copper-capped vias in U2 pad 25 and U6 pad 15. There are two in each exposed pad. The drawings use footprint geometry for assembly and simplified 3D shapes for selected components.

## Radio and USB3

The STM32 already uses both USB controllers. A1 brings out its own native serial/JTAG connector and a separate USB boot path. It adds Wi-Fi and BLE without sharing either STM32 data pair. Radio and MCU exchange 115200 baud UART traffic. The 10 kΩ pull-down on PC7 keeps the two directions isolated through reset. U11 uses VCCA from the MCU and VCCB from A1, and enters high impedance when a rail is absent. The firmware reserves PC7 for enable, and tri-states PA9 and PA10 when the link is off. The XIAO runs the radio stack so a wired console stays available during wireless configuration.

A1 mounts on two 1 × 7 male strips, 15.24 mm between rows. Fit two Samtec TSW-107-07-G-S strips and use a removable 2.54 mm shunt such as Harwin M7567-05 on J10. These mechanical accessories accompany the A1 and J10 placements. Keep the XIAO battery pads isolated. Route the supplied antenna cable to the outside of the insulating housing and keep the radiating element away from copper and metal.

J10 passes J1 VBUS through D8 to A1. Open J10 before powering A1 via USB3 to disconnect the two 5 V sources. A1 has a separate 3.3 V supply and 10 µF at the power input. Power the radio from USB3 when running U1 from the cell. Budget for the charger, STM32 board, radio transmit peaks and external loads. For a PC console with limited port current, disconnect the cell and use separate USB3 power with J10 open.

## Power path

J1 and a protected one-cell 4.2 V LiPo feed VSYS through separate SS34 diodes. This simple OR circuit provides no pack protection, undervoltage cutoff or intelligent load sharing. J8 positive is pin 1. A discharged cell can put VSYS below 3 V after the diode drop. The TPS63021 fixed regulator has a 1.8–5.5 V operating input range and targets 3.3 V at approximately 1 A peak here. It can operate on both sides of 3.3 V. At 3 V VSYS and an assumed 90% efficiency, 1 A out requires about 1.22 A in. Allow for DC bias in the MLCCs and observe rail transients with the actual load. D7 uses the V6 pixel at its low supply boundary.

MCP73831 charges from J1. With the 2 kΩ program resistor the nominal current is 500 mA. The maximum theoretical heating at 5 V and a 3.0 V cell in constant-current operation is about 1 W. Thermal regulation can reduce current. Use a source budgeted for the charger plus the operating board. J1 has fixed Rd resistors and does not measure advertised current. Avoid drawing a combined 500 mA charge plus system load from a limited PC port. Use a protected cell rated for both the charging current and the peak discharge. PC0 measures half the cell voltage through 100 kΩ / 100 kΩ with 100 nF filtering. PE3 monitors divided STAT. A low reading alone cannot distinguish charging from an absent charger.

## USB-C 2 selection

Both controllers run at USB full speed (12 Mbit/s). USB 1 uses the FS block, USB 2 uses the embedded FS PHY on the HS block. There is no ULPI PHY. Neither CC nor VBUS has automatic role detection. Configure the corresponding controller explicitly. J2 does not supply VSYS in device mode.

| Assembly | JP1 and JP2, each | JP3 | PC6 |
|---|---|---|---|
| Device, default assembly | Bridge 1–2 for 5.1 kΩ Rd | Open | Low |
| Bench host | Bridge 2–3 for 56 kΩ Rp | Closed | High after supply checks |

All solder links arrive open on bare boards. Switch roles only with power and cables removed. Wick off the old links before bridging the opposite side and check continuity. Three exposed pads allow an accidental all-pad solder bridge. A maintained break-before-make switch or dedicated Type-C controller would be needed for a physical interlock. JP3 isolates the P-channel MOSFET body diode from an externally driven J2 VBUS in device mode. Q1 defaults off and F1 has a nominal 0.5 A hold rating. The PTC is a thermal device with a time-dependent trip curve.

Host mode requires an independently regulated 5 V feed on VSYS. Neither a single cell nor the diode-reduced J1 rail provides reliable 5 V host power. Check the voltage at J2 under load. Rp is tied to switched VBUS2 so the host circuit energizes VBUS before detecting a sink. Use a known sink on the bench. Automatic attach detection, source current control and reverse blocking would be needed for a general-purpose compliant Type-C host.

## Clocking and routing

Y1 and Y2 are independent 25 MHz crystals. The LAN8720A produces the 50 MHz RMII reference for PA1. Release PA3 after the PHY supply and clock settle, then read PHY address 0. The 10 pF crystal load assumes 2.5 pF stray. Use a buffered clock output or low-capacitance probe to evaluate oscillator error. No LSE is fitted, so PC14 and PC15 reach the headers.

The 0.18 mm USB data traces stay together on F.Cu over In1, with no vias. The [route report](net_lengths.csv) measures all copper on a net, including branches and both connector faces. It is not a flight-time measurement. USB1 D−/D+ total 44.316/47.863 mm and USB2 total 38.448/41.994 mm. Have the fabricator calculate differential impedance against its actual stack before specifying 90 Ω. The 0.40 mm power class carries the main rails. A 0.057 mm-long VSYS segment within U6 is 0.2398 mm wide. Short pad and plane escapes also use smaller widths. See [measured widths](geometry.txt).

The autorouted RMII, QSPI and SD buses have unequal lengths. RMII REF_CLK totals 21.118 mm, TXD1 62.669 mm and RXD0 39.471 mm. The QSPI clock totals 47.394 mm versus 16.756 mm on IO1. Check setup and hold at the receivers, particularly after layer changes. Begin storage bring-up at low clock rates, sweep up while checking reads and writes, and use four-byte addressing across the entire 128 MiB NOR. Confirm RMII margins at 50 MHz and measure supply droop during simultaneous network and storage transfers before a production run.

## Field interfaces

The MCU has two FD-capable controllers. U8 and U9 implement classic CAN up to 1 Mbit/s. Use classic frames. J5 and J6 are H/L/GND and J7 is RS-485 A/B/GND. JP4, JP5 and JP6 respectively add 120 Ω across each pair. Leave them open unless that connector is a physical bus end. PD10 defaults low for receive. Set it high before transmitting and release it after the last stop bit. The buses share board ground and have no galvanic isolation.
