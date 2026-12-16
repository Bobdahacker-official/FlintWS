# Quantz M1 · Board gallery

[Project](../README.md) · [Pin assignments](../docs/pinout.csv) · [Assembly guide](../docs/assembly.pdf)

Twenty-one views generated from the Rev F KiCad board. Open any image for the full resolution. The 3D views use standard KiCad geometry and simplified local models for selected parts. Use the land patterns and connector drawings for mechanical dimensions.

## Assembled

![Assembled board viewed from the field connector edge](../docs/assembled.png)

| Component side | Reverse and header labels |
|---|---|
| ![Assembled top](01-assembled-top.png) | ![Assembled back](02-reverse.png) |

## Wireless module

![XIAO ESP32-C3, service port and test pads](18-radio.png)

[Case only](../Case/) · [Complete assembly](../Full/)

## Connector tour

![USB and Ethernet edge overview](14-connector-edge.png)

| J1 and J2 · USB-C | J3 · Ethernet |
|---|---|
| ![Both full-speed USB receptacles](03-usb-pair.png) | ![HR911105A with integrated magnetics](04-rj45.png) |
| **J4 · microSD** | **J8 · Single-cell battery** |
| ![MicroSD card slot](06-microsd.png) | ![Battery jack and polarity](08-battery.png) |
| **J5 to J7 · CAN1, CAN2, RS-485** | **J9 · Three-pin SWD** |
| ![Outward-facing wire entries](05-field-buses.png) | ![JST-SH debug connector](07-debug-port.png) |

## Populated details

| U1 · STM32H743VIT6 | U2 · RMII PHY and 25 MHz crystal |
|---|---|
| ![LQFP controller](09-controller.png) | ![LAN8720A and clock](13-ethernet-phy.png) |
| **U6 · 3.3 V buck-boost** | **U7 · 128 MiB NOR** |
| ![Power path and converter](11-power.png) | ![Quad SPI flash](10-storage-flash.png) |
| **Boot, reset, user and test pads** | **Underside · QR and expansion** |
| ![Controls and test strip](12-controls.png) | ![Reverse angle](15-underside.png) |

## Bare board

| Front · Land patterns | Back · Header legends |
|---|---|
| ![Bare board, angled front](16-bare-front.png) | ![Bare board, angled back](17-bare-back.png) |
| ![Component side at 62 pixels per millimetre](../docs/top.png) | ![Reverse at 62 pixels per millimetre](../docs/bottom.png) |

[Combined artwork at full resolution](../docs/Quantz_M1.png) · [Copper layer readback](../docs/VERIFICATION.md)
