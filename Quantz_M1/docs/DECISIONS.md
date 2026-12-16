# Rev F engineering decisions

## Mechanical layout

The 99 × 96 mm outline retains the 65 × 96 mm controller section and leaves room for the RJ45 shell, twin USB-C openings, field wiring, battery lead, microSD ejection, two rows of 24 header pins and 4 mm mounting offsets. Each corner has a 2 mm chamfer. All components mount from the top. The battery cable exits through the lid above J8, the three terminal blocks and card face the lower edge, and the debug connector mates vertically near the lower right. The SWD connector has no VTref. A probe that needs VTref can use TP1.

The target stack uses white silk over black mask and ENIG pads. Outer copper is 35 µm and inner copper 17.5 µm. The FR-4 dielectric sequence is 0.110 / 1.255 / 0.110 mm, with nominal 10 µm mask per face. In1 is solid ground, In2 is 3V3. Local ground pours guard the two crystals. Vias are 0.50 / 0.30 mm. Request filled, planarized, copper-capped vias in U2 pad 25 (two), U6 pad 15 (two) and U12 pad 17 (four). The drawings use footprint geometry for assembly and simplified 3D shapes for selected components.

## Radio power and USB3

[Assembly procedure](../Manufacturing/) · [Seeed XIAO ESP32C3 schematic](https://files.seeedstudio.com/wiki/XIAO_WiFi/Resources/Seeeduino-XIAO-ESP32C3-SCH.pdf)

The design uses a modified A1. Remove the charger marked U1 **on the XIAO only**. Leave the main STM32 in place. Keep the module's Q1, D1, F1 and regulator U2. Isolate pad 14 from board power and wire switched VSYS at TP12 to the underside BAT+ pad. Pad 13 provides the common return. This manual connection is outside the PCB netlist. Never attach another cell directly to A1.

The module's local power selector gives USB3 priority when connected. With USB3 absent, A1 runs from switched VSYS on J1 or battery. USB3 can keep A1 alive after main shutdown. Removing the module charger prevents it from charging into this supply. Measure reverse current at both inputs and check RF_3V3 at TP8 during transmit bursts as the cell approaches cutoff. The module regulator has less headroom than the STM32 buck-boost at low cell voltage.

UART1 uses PA9 and PA10 at 115200 baud. U11 has a separate rail on each side. A 10 kΩ pull-down on PC7 holds its paths off during reset. With a rail absent U11 enters high impedance. Firmware releases both UART pins when the link is off.

## Power path and shutdown

U12, a BQ24074, takes J1 at 5 V and a protected single-cell LiPo at J8, pin 1 positive. EN1 high and EN2 low select the 500 mA input limit (475 mA typical). The system load has priority and the battery can supplement it. R50 at 3.6 kΩ targets roughly 247 mA charge current. TMR and ITERM use default timing and termination. The charger regulates its die temperature. R49 fixes TS at 10 kΩ, so **the pack must provide its own thermal protection** along with overcharge, short-circuit and deep-discharge protection. Use a 4.2 V full-charge pack rated for the charging current and peak system load. PC0 senses divided VBAT and PE3 monitors charge status.

PATH reaches approximately 4.4 V on external power. The TLV803EA30 supervisor pulls DRIVE low below about 3.08 V to cut the system load. It does not disconnect the charger or the cell monitor. SW4 starts the Q4/Q3 switch, PE15 holds it through D10, and C58 bridges short reset intervals. Q5 signals the button on active-low PE14. Firmware blocks power-down while USB storage is in use and releases PE15 after shutdown. Release SW4 to complete switch-off. U6 supplies regulated 3.3 V from VSYS.

## USB ports

J1 and J2 are centred at X 48 and 64.5 mm. Both STM32 interfaces operate at full speed (12 Mbit/s). J1 uses OTG_FS for the console. J2 uses the embedded full-speed PHY of OTG_HS for mass storage. Bridge JP1 and JP2 each from pad 1 to 2 for Rd, leave JP3 open and keep PC6 low. J2 does not power the board. Do not inject 5 V on VSYS. The design has fixed CC resistors and no automatic role negotiation. Qualify attach, suspend and supply current with the proposed USB host before distribution.

## Onboard disk and RTC

U14 and U15 are MKDV64GCL-STP devices. Each is rated at 7,382 MB by the manufacturer. Firmware reads both CSD registers and concatenates the 512-byte sectors in chip order for J2. There is no redundancy. PE13 and PE12 select the devices, with PE11 SCK, PE10 MOSI and PE9 MISO. This software SPI bus prioritizes compatibility over throughput. J4 remains a separate microSD interface.

U16 is a DS3231MZ+ with a 3 V backup at J11, positive on pin 1. PE7 and PE8 form the open-drain clock and data pair with 4.7 kΩ pull-ups. Factory provisioning sets UTC. Use an insulated primary cell with leads and keep it separate from J8.

## Clocking and routing

Y1 and Y2 are independent 25 MHz crystals. The LAN8720A produces the 50 MHz RMII reference for PA1. Release PA3 after the PHY supply and clock settle, then read PHY address 0. The 10 pF crystal load assumes 2.5 pF stray. Use a buffered clock output or low-capacitance probe to evaluate oscillator error. No LSE is fitted, so PC14 and PC15 reach the headers.

The 0.18 mm USB data traces (0.20 mm on short J2 sections) stay together on F.Cu over In1, with no vias. The [route report](net_lengths.csv) measures all copper on a net, including branches and both connector faces. It is not a flight-time measurement. USB1 D−/D+ total 44.316/47.863 mm and USB2 total 43.948/47.494 mm. Have the fabricator calculate differential impedance against its actual stack before specifying 90 Ω. The 0.40 mm power class carries the main rails. A 0.057 mm-long VSYS segment within U6 is 0.2398 mm wide. Short pad and plane escapes also use smaller widths. See [measured widths](geometry.txt).

The autorouted RMII, QSPI and SD buses have unequal lengths. RMII REF_CLK totals 21.118 mm, TXD1 62.669 mm and RXD0 39.471 mm. The QSPI clock totals 47.394 mm versus 16.756 mm on IO1. Check setup and hold at the receivers, particularly after layer changes. Begin storage bring-up at low clock rates, sweep up while checking reads and writes, and use four-byte addressing across the entire 128 MiB NOR. Confirm RMII margins at 50 MHz and measure supply droop during simultaneous network and storage transfers before a production run.

## Field interfaces

The MCU has two FD-capable controllers. U8 and U9 implement classic CAN up to 1 Mbit/s. Use classic frames. J5 and J6 are H/L/GND and J7 is RS-485 A/B/GND. JP4, JP5 and JP6 respectively add 120 Ω across each pair. Leave them open unless that connector is a physical bus end. PD10 defaults low for receive. Set it high before transmitting and release it after the last stop bit. The buses share board ground and have no galvanic isolation.
