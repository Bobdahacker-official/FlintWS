# Quantz M1 Rev F firmware

[Factory programming and labels](../Manufacturing/) · [Release images](images/) · [SHA-256 manifest](images/SHA256SUMS)

The STM32H743 runs FreeRTOS V11.2.0. Two independently linked TinyUSB 0.18.0 device stacks handle the J1 serial console and J2 mass-storage drive at the same time. The ESP32-C3 runs MicroPython 1.27.0 from its own flash. USB3 gives direct access to that module.

## First connection

Press SW4, then open J1. Send `setup`. Join the returned WPA2 network using the temporary key and open the returned URL, typically http://192.168.4.1. The dashboard supports network selection, Wi-Fi status, Bluetooth LE controls and saved-network removal. It accepts one client and closes after ten minutes or on `setup off`. Each setup session gets a fresh password.

[Mobile dashboard preview with simulated data](dashboard.png)

A successful join saves the network and password in plaintext in `station.json` on A1. Use `forget` before transferring the unit. A reset attempts to reconnect to the saved network. USB3 provides physical access to the MicroPython console.

## Storage and power

Format the empty J2 drive once during assembly. The firmware presents both onboard SD NAND devices as a single disk. The base OS leaves the separate microSD, QSPI, Ethernet, CAN and RS-485 interfaces to application firmware. Eject the disk at the host before shutdown. Hold SW4 for 1.5 seconds and release, or type `poweroff`. If the board reports a mounted drive, eject and retry. Unplug USB3 to remove independent radio power.

## Daily use

Open the J1 serial port at 115200 with DTR asserted and a newline terminator. The console accepts up to 255 bytes per command. Wait for each response, especially during a scan. Incoming characters are not echoed by the board. LED A pulses once per second. LED B shows that PC7 has enabled the UART buffer. Hold USER through a reset for an isolated UART at boot.

| Command | Action |
|---|---|
| `id`, `slot` | QMF- followed by the USB serial (24 hex digits), and active application address, generation and confirmation state |
| `storage` | Number of 512-byte sectors on the combined disk |
| `clock`, `clock 20260801143000` | Read UTC or set year, month, day, hour, minute and second (2000–2099) |
| `setup`, `setup off` | Start or close the browser dashboard |
| `forget`, `leave` | Erase saved credentials and disconnect, or disconnect until restart |
| `poweroff` | Request shutdown after host ejection |
| `help`, `version` | Local commands, usable without A1 |
| `link off`, `link on` | Disconnect or enable U11 and the STM32 UART. Keep PC7 low to isolate the link. |
| `status` | Radio name, station status, address, pending join, BLE state and client count |
| `scan` | Up to 16 nearby networks by signal strength. Each entry gives SSID bytes in hex, channel, dBm and authentication mode. |
| `join ["Lab WiFi","passphrase"]` | Start a 2.4 GHz station connection. Use JSON escaping. Query status until an address appears or the 30 second join window ends. |
| `dns example.org` | Resolve an IPv4 address |
| `ble on`, `ble off` | Start or stop advertising as Quantz followed by a unique device suffix |
| `ble send hello` | Update the readable TX value and notify subscribed peers, 1–20 UTF-8 bytes |
| `ble read` | Get the latest RX payload as hex |

The BLE peripheral uses the Nordic UART Service UUID 6E400001-B5A3-F393-E0A9-E50E24DCCA9E. Write to 6E400002 and subscribe to 6E400003 with the same suffix. The mailbox is open to nearby clients while enabled. BLE writes stay in the mailbox. The dashboard and J1 control the radio. Ctrl-C in the USB3 MicroPython console interrupts the service and Ctrl-D restarts it.

## Routine updates

Use a trusted release. Install dependencies with `python -m pip install -r requirements.txt` in this directory. Close serial monitors and keep J1 powered. Eject and unplug J2. Substitute the actual J1 and USB3 device paths below. Update one processor at a time.

**STM32 on J1.** With the OS running, hold USER and run the following command. Release USER when the tool prompts. Wait for the same unit to reappear and confirm its new slot.

```sh
python update.py main /dev/ttyACM0
```

The bootloader stays in sector 0. Each application has one 128 KiB sector, A at 0x08020000 and B at 0x08120000. The updater writes the inactive image, checks CRC32 and publishes its header last. The loader records one attempt before the trial. After three seconds the application checks startup flags and storage presence before confirming. A reset before confirmation or a watchdog timeout selects the previous valid confirmed image. Check `slot` after reconnecting. An abandoned serial transfer times out after 15 seconds.

**ESP32-C3 on USB3.** Leave BOOT released and run the following command against the radio port.

```sh
python update.py radio /dev/ttyACM1
```

The tool sends the bundled radio service and dashboard to the inactive file via mpremote, compares SHA-256 and stages a trial. The loader consumes the pending flag before launch. Six seconds of operation with a heartbeat promotes the new file. An exception or watchdog reset before promotion returns to the previous service. Check `status` on J1 after ten seconds. Allow up to 30 seconds for a stalled trial to reset.

Recovery applies to startup failures before confirmation. These update paths use integrity checks without publisher signatures. Replacing the STM32 loader or the MicroPython runtime requires the [factory procedure](../Manufacturing/), which erases existing settings.

## Rebuild

Run `python test_radio.py` on a host with Python 3.10 or newer to exercise the serial parser, Wi-Fi scan and timeout handling, DNS and the BLE mailbox with simulated drivers.

Use GNU Make, Git, Arm GNU Toolchain with Newlib, and Python 3. The pinned upstream revisions and commits are in [deps.sh](deps.sh). The STM32 target uses the 25 MHz crystal for PLL1Q at 48 MHz, HSI64 for the CPU, DTCM for the scheduler, and no USB DMA. Both interfaces use development USB IDs (CAFE:4001 and CAFE:4002). Assign authorized production IDs in stm32/descriptors.c and rebuild before commercial distribution.

```sh
bash deps.sh
make
python -m pip install -r requirements.txt
python pack_radio.py
python release.py
python program.py
```

The packer checks the upstream digest and partition boundary, then remounts the resulting filesystem to compare main.py byte for byte. [MicroPython firmware](https://micropython.org/download/ESP32_GENERIC_C3/) · [VFS startup logic](https://github.com/micropython/micropython/blob/v1.27.0/ports/esp32/main.c) · [Station API](https://docs.micropython.org/en/v1.27.0/library/network.WLAN.html) · [BLE API](https://docs.micropython.org/en/v1.27.0/library/bluetooth.html) · [Cortex-M interrupt priorities](https://www.freertos.org/Documentation/02-Kernel/03-Supported-devices/04-Demos/ARM-Cortex/RTOS-Cortex-M3-M4) · [License texts](licenses/)
