# Quantz M1 · Pin assignments and source notes

[All 703 terminals](pinout.csv) · [Schematic](schematic.pdf) · [Extracted library names](../pins.json)

The CSV is ordered by device and pin. It includes no-connects, signal names, header assignments and MCU selections. Shield contacts and repeated lands sharing the same reference and pad number form one logical terminal. The local symbols preserve these numbers.

## U1 · STM32H743VIT6

ST [DS12110 Rev 11](https://www.st.com/resource/en/datasheet/stm32h743vi.pdf), section 5, LQFP100 drawing, pin definitions and Table 10, and KiCad 9 MCU_ST_STM32H7 / STM32H743VITx define this mapping. [AN4938](https://www.st.com/resource/en/application_note/an4938-getting-started-with-stm32h74xig-and-stm32h75xig-mcu-hardware-development-stmicroelectronics.pdf) covers H7 supplies, oscillators, reset and boot. [AN4488](https://www.st.com/resource/en/application_note/an4488-getting-started-with-stm32f4xxxx-mcu-hardware-development-stmicroelectronics.pdf) provides context for STM32F4 devices. The H7 document governs the implementation.

| Peripheral | MCU pads in signal order | Selection and signal order |
|---|---|---|
| USB 1 | PA11, PA12 | AF10 OTG_FS DM, DP |
| USB 2 | PB14, PB15 | AF12 OTG_HS DM, DP using the embedded full-speed PHY |
| RMII management | PA1, PA2, PC1 | AF11 REF_CLK, MDIO, MDC |
| RMII receive | PA7, PC4, PC5 | AF11 CRS_DV, RXD0, RXD1 |
| RMII transmit | PB11, PB12, PB13 | AF11 TX_EN, TXD0, TXD1 |
| FDCAN1 and FDCAN2 | PD0, PD1 and PB5, PB6 | AF9 RX, TX on each |
| SDMMC1 | PC8, PC9, PC10, PC11, PC12, PD2 | AF12 D0, D1, D2, D3, CK, CMD |
| QUADSPI bank 1 | PB2, PB10, PD11, PD12, PE2, PD13 | AF9 CLK, NCS, IO0, IO1, IO2, IO3 |
| USART3 | PD8, PD9 | AF7 TX, RX |
| SWD | PA13, PA14 | AF0 SWDIO, SWCLK |
| RGB | PA8 | AF1 TIM1_CH1 or GPIO |
| Battery | PC0 | Analog ADC123_INP10 |
| Oscillator | PH0, PH1 | Dedicated HSE IN, OUT |
| Inputs | PA0, PE3, PD3 | USER, divided charge status, card detect |
| Outputs | PC6, PA3, PD10, PD4, PD5 | Host enable, active-low PHY reset, RS-485 direction, LED A, LED B |

VDD pins 11, 27, 50, 75, 100 each have 100 nF. VSS pins 10, 26, 49, 74, 99 and VSSA 19 use ground. VDDA 21, VREF+ 20 and backup VBAT 6 use 3V3. The cell net VBAT is separate from U1 pin 6. VCAP pins 48 and 73 have 2.2 µF each on the common VCAP net. Pin 94 has a 10 kΩ boot pulldown and pin 14 has the NRST button and 100 nF.

45 port pins serve the core and 37 reach JH1/JH2. Reserve PA9, PA10 and PC7 for the radio, PE15 and PE14 for power, PE13–PE9 for NAND and PE8–PE7 for the RTC. The two PC2_C and PC3_C pads have analog switch restrictions. Consult DS12110 before using them as digital IO. PB13 is assigned to Ethernet. Neither PA9 nor PB13 senses USB VBUS. Select the USB role in firmware and avoid enabling both Ethernet and alternate USB functions on shared pads.

## Ethernet

- U2 uses Microchip [LAN8720A DS00002165B](https://ww1.microchip.com/downloads/en/DeviceDoc/00002165B.pdf), pin table and sections 3.7–3.8, the [QFN schematic checklist](https://ww1.microchip.com/downloads/en/DeviceDoc/LAN8720A%20QFN%20Rev%20D%20Schematic%20Checklist.pdf), and KiCad Interface_Ethernet / LAN8720A. Pads 1, 9, 19 take 3V3 and exposed pad 25 takes GND. Pad 6 has 4.7 µF and 470 pF. Pads 4/5 use Y2. Pads 2/3 have low straps for REFCLKO and the internal regulator with active-high LED drive. Address pad 10 is low, and 7/8/11 use internal high mode straps. Pads 12/13 are MDIO/MDC, 14 is REFCLKO, 15 reset, 16–18 TXEN/D0/D1, 20–23 TX−/TX+/RX−/RX+ and 24 RBIAS. R6 is 12.4 kΩ, R12 is 1.5 kΩ and the four line pulls are 49.9 Ω.
- J3 uses the [HR911105A drawing](https://datasheet.lcsc.com/datasheet/pdf/0ad5e0c00dfc47fb8e582f15f877f290.pdf?productCode=C12074), page 1, with the KiCad HanRun land pattern. TX 1/2, RX 3/6, supply centre taps 4/5, NC 7, ground 8 and shield, green LED 9+/10−, yellow LED 12+/11−. This design bonds shields to circuit ground.
- Y1 and Y2 use the [ECS-33B drawing](https://ecsxtal.com/store/pdf/ECS-33B.pdf) and [10 pF load option](https://www.digikey.com/en/products/detail/ecs-inc/ECS-250-10-33B-CKY-TR3/15518895). Pads 1/3 carry the resonator and 2/4 are grounded. Equal 15 pF capacitors give 7.5 pF in series. An estimated 2.5 pF parasitic load brings the total to 10 pF.

## USB, battery and regulator

- U3 and U4 follow ST [USBLC6-2SC6](https://www.st.com/resource/en/datasheet/usblc6-2sc6.pdf) package and application drawing. 1/6 carry D− and 3/4 carry D+, 2 is GND and 5 senses local VBUS. The KiCad HRO TYPE-C-31-M-12 footprint supplies the A/B contact numbering. A5/B5 are separate CC lines. A6/B6 and A7/B7 are paired. SBU is unused.
- Q1 [AO3401A](https://www.aosmd.com/sites/default/files/res/datasheets/AO3401A.pdf) and Q2 [2N7002](https://assets.nexperia.com/documents/data-sheet/2N7002.pdf) use SOT-23 gate 1, source 2 and drain 3. Q1 sources from VSYS and Q2 sinks the gate drive.
- U12 follows the [BQ24074 pin table and EN1/EN2 settings](https://www.ti.com/lit/ds/symlink/bq24074.pdf). U13 uses the [TLV803E open-drain supervisor](https://www.ti.com/lit/ds/symlink/tlv803e.pdf). See the [power path](DECISIONS.md) for the pack requirements.
- U6 follows TI [TPS63020 / TPS63021 SLVS916I](https://www.ti.com/lit/ds/symlink/tps63020.pdf), pin functions, Figure 7, Table 4 and DSJ package drawing. VINA 1 gets 100 nF to GND. Pin 2 and thermal pad 15 are ground. FB 3 senses VOUT 4/5. L2 6/7 and L1 8/9 connect to the [1.5 µH XFL4020](https://www.coilcraft.com/getmedia/50632d43-da1b-4cdb-8ab4-3029cab51df3/xfl4020.pdf). VIN 10/11 and EN 12 use VSYS, PS/SYNC 13 is low and PG 14 has a 1 MΩ pull-up. Input capacitance is 2 × 10 µF and output is 3 × 22 µF. The fixed 3.3 V part uses the revised VINA bypass circuit. [AP63203](https://www.diodes.com/assets/Datasheets/AP63200-AP63201-AP63203-AP63205.pdf) requires 3.8 V minimum input.

## Storage, buses and controls

- U14/U15 follow the [MK STP SD NAND datasheet, pages 6 and 20](https://www.sd-nand.com/datasheet/MK%20SD%20NAND_STP%20SD2.0%288_16_32_64Gb%29%20Datasheet%20202305%20Rev%201.3.pdf). The LGA8 order is NC, CS, SCK, ground, MOSI, MISO, NC and 3V3.
- U16 follows the [DS3231M 8-pin drawing](https://www.analog.com/media/en/technical-documentation/data-sheets/ds3231m.pdf). VCC is pin 2, ground 5, backup 6, SDA 7 and SCL 8.
- U7 uses Winbond [W25Q01JV](https://www.mouser.com/datasheet/2/949/Winbond_Electronics_Corporation_09_06_2024_W25Q01J-3501286.pdf), SOIC-16 pin table and address-mode instructions. IO3, VCC, internally pulled-up RESET occupy 1–3. Pads 7–10 carry CS, IO1, IO2, GND. 15/16 are IO0 and CLK. Pads 4–6 and 11–14 are NC. Use four-byte addresses above 16 MiB.
- J4 uses KiCad Micro_SD_Card_Det2 and the Hirose DM3AT footprint. 1–8 are D2, D3, CMD, 3V3, CLK, GND, D0, D1. Pin 9 senses the contact to ground on 10, and 11 grounds the shield.
- U8/U9 use TI [SN65HVD230](https://www.ti.com/lit/ds/symlink/sn65hvd230.pdf) and KiCad SN65HVD230. Pins 1–8 are D, GND, VCC, R, Vref open, CANL, CANH and Rs grounded. U10 uses the Analog Devices [MAX3485](https://www.analog.com/media/en/technical-documentation/data-sheets/MAX3483-MAX3491.pdf) eight-pin drawing. Pins 1–8 are RO, /RE, DE, DI, GND, A, B, VCC. The receiver enable and driver enable share PD10.
- D7 uses [WS2812B-2020-V6](https://www.world-semi.com/web/userfiles/productfile/WS2812B-2020-V6_V1.0_EN.pdf) and KiCad WS2812B-2020. DOUT 1 is open, 2 is GND, 3 is DIN and 4 is 3V3. This revision lists 3.3 V at the lower supply limit. Preserve the V6 suffix when sourcing.



## Rev F wireless circuit

| Signal | U1 / JH1 | U11 | A1 |
|---|---|---|---|
| Host transmit | PA9 AF7 USART1_TX / 17 | A1 pin 5 to B1Y pin 8 | D3 GPIO5, pad 4, UART1 RX |
| Host receive | PA10 AF7 USART1_RX / 18 | A2Y pin 4 from B2 pin 1 | D2 GPIO4, pad 3, UART1 TX |
| Enable | PC7 output / 16 | OE pin 6, R48 to ground | Both paths active high |
| Supplies | 3V3 and GND | VCCA 3, GND 2, VCCB 7 | Pad 12 local 3V3, pad 13 GND, pad 14 5 V isolated (NC) |

The STM32 mapping follows DS12110 and the H743 pin controller table. The two radio GPIOs avoid strap pins 2, 8 and 9, UART0 and USB pins 18/19. A1 pin numbering runs from D0 at pad 1 to D6 at pad 7 and returns from D7 at pad 8 to 5 V at pad 14. The project uses a through-hole adaptation of the two 2.54 mm pitch rows in Seeed's footprint. [STM32H743 pin definitions](https://github.com/torvalds/linux/blob/master/drivers/pinctrl/stm32/pinctrl-stm32h743.c) · [Seeed pin map, external antenna and power](https://wiki.seeedstudio.com/XIAO_ESP32C3_Getting_Started/) · [Footprints](https://files.seeedstudio.com/wiki/XIAO-KiCad-Library/New_XIAO_Series_Footprints.zip)

The TXU0202DCUR uses the 8-pin DCU package and fixed opposite directions. C46 and C47 bypass the two rails independently. USB3 resides entirely on the module. [TI SCES942A table 6-1](https://www.ti.com/lit/ds/symlink/txu0202.pdf) · [ESP32-C3 datasheet](https://documentation.espressif.com/esp32-c3_datasheet_en.pdf) · [Native USB serial and JTAG](https://docs.espressif.com/projects/esp-idf/en/stable/esp32c3/api-guides/usb-serial-jtag-console.html)

[Seeed module schematic](https://files.seeedstudio.com/wiki/XIAO_WiFi/Resources/Seeeduino-XIAO-ESP32C3-SCH.pdf) · [Required A1 wiring](../Manufacturing/)
