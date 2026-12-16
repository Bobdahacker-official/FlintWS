# Quantz M1 Rev E firmware

The factory load pairs FreeRTOS V11.2.0 and TinyUSB 0.18.0 on U1 with a Wi-Fi and BLE service on A1. The two images boot independently. U1 runs the scheduler, heartbeat, USB1 CDC console and buffered USART1 link. A1 runs MicroPython 1.27.0 with the radio service in LittleFS. The STM32 image dedicates J1 to CDC and leaves J2 host power disabled. Ethernet, CAN, RS-485, microSD, QSPI and USB2 are available for application firmware.

## Factory load

Use the [release images](images/) for new assemblies. U1 takes [quantz-e.bin](images/quantz-e.bin) at 0x08000000, or [quantz-e.hex](images/quantz-e.hex) with addresses embedded. A1 takes [xiao-c3-factory.bin](images/xiao-c3-factory.bin) at 0x0. This 4 MiB factory image replaces the entire module flash, including saved settings. Use ESP32-C3 revision 3 or later. Image hashes are in [SHA256SUMS](images/SHA256SUMS).

1. Remove the J10 shunt, disconnect the battery and fit the antenna. Power U1 through J1 and connect USB3 to the XIAO. Attach an ST-Link to J9 in SWCLK, GND, SWDIO order. Use TP1 for target voltage reference. Use a single attached ST-Link.
2. Install STM32CubeProgrammer with its CLI on PATH. From this directory, install the pinned Python dependencies with `python -m pip install -r requirements.txt`. Replace device paths below with the USB3 and USB1 serial ports on the fixture.
3. Run the factory command. It checks the release, contacts both chips, programs the ESP32-C3, reads back flash, then programs, verifies and resets the STM32. If A1 needs manual entry, hold its BOOT button while tapping RESET. Release BOOT before flashing.
4. Open the J1 console after enumeration. The probe checks the OS version, the radio identity, BLE advertising control and a Wi-Fi scan. For a link test, join the fixture network, resolve a hostname and exchange a BLE message with a second device. Disconnect both cables before fitting J10 for single-input operation.

```sh
python program.py
python program.py --factory /dev/ttyACM1
python program.py --probe /dev/ttyACM0
```

## Daily use

Open the J1 serial port at 115200 with DTR asserted and a newline terminator. The console accepts up to 255 bytes per command. Wait for each response, especially during a scan. Incoming characters are not echoed by the board. LED A pulses once per second. LED B shows that PC7 has enabled the UART buffer. Hold USER through a reset for an isolated UART at boot.

| Command | Action |
|---|---|
| `help`, `version` | Local commands, usable without A1 |
| `link off`, `link on` | Disconnect or enable U11 and the STM32 UART. Keep PC7 low to isolate the link. |
| `status` | Radio name, station status, address, pending join, BLE state and client count |
| `scan` | Up to 16 nearby networks by signal strength. Each entry gives SSID bytes in hex, channel, dBm and authentication mode. |
| `join ["Lab WiFi","passphrase"]` | Start a 2.4 GHz station connection. Use JSON escaping. Query status until an address appears or the 30 second join window ends. |
| `dns example.org`, `leave` | Resolve an IPv4 address or shut down Wi-Fi |
| `ble on`, `ble off` | Start or stop advertising as Quantz followed by a unique device suffix |
| `ble send hello` | Update the readable TX value and notify subscribed peers, 1–20 UTF-8 bytes |
| `ble read` | Get the latest RX payload as hex |

The BLE peripheral uses the Nordic UART Service UUID 6E400001-B5A3-F393-E0A9-E50E24DCCA9E. Write to 6E400002 and subscribe to 6E400003 with the same suffix. The mailbox is open to nearby clients while enabled. BLE writes stay in the mailbox. Only local serial commands control the radio. For maintenance, remove J10 before connecting USB3. Ctrl-C in the USB3 MicroPython console interrupts the service and Ctrl-D restarts it.

## Rebuild

Run `python test_radio.py` on a host with Python 3.10 or newer to exercise the serial parser, Wi-Fi scan and timeout handling, DNS and the BLE mailbox with simulated drivers.

Use GNU Make, Git, Arm GNU Toolchain with Newlib, and Python 3. The pinned upstream revisions and commits are in [deps.sh](deps.sh). The STM32 target uses the 25 MHz crystal for PLL1Q at 48 MHz, HSI64 for the CPU, DTCM for the scheduler, and no USB DMA. The console uses TinyUSB's example development VID/PID and the chip UID as serial number.

```sh
bash deps.sh
make
python -m pip install -r requirements.txt
python pack_radio.py
(cd images && sha256sum quantz-e.bin quantz-e.hex xiao-c3-factory.bin > SHA256SUMS)
python program.py
```

The packer checks the upstream digest and partition boundary, then remounts the resulting filesystem to compare main.py byte for byte. [MicroPython firmware](https://micropython.org/download/ESP32_GENERIC_C3/) · [VFS startup logic](https://github.com/micropython/micropython/blob/v1.27.0/ports/esp32/main.c) · [Station API](https://docs.micropython.org/en/v1.27.0/library/network.WLAN.html) · [BLE API](https://docs.micropython.org/en/v1.27.0/library/bluetooth.html) · [Cortex-M interrupt priorities](https://www.freertos.org/Documentation/02-Kernel/03-Supported-devices/04-Demos/ARM-Cortex/RTOS-Cortex-M3-M4) · [License texts](licenses/)
