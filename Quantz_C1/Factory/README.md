# Bring-up and recovery

## Power fixture

Program the STUSB4500 at U3 through TP1–TP5 with fixture pull-ups. The pads in order are ground, SDA, SCL, reset and POWER_OK2. Keep the 5 V discovery profile, set PDO2 to 15 V at 3 A and select active-low POWER_OK2 for the second profile. Disable PDO3. Read back the settings, cycle J5 with a 15 V capable PD source and check TP5, VIN at TP7, 3.3 V at TP8, 5 V at TP9 and 1.8 V at TP10 relative to TP11.

## Boot firmware and operating system

1. From Quantz_C1, run [Factory/build-loader.sh](build-loader.sh) to generate `.build/spi/Quantz-C1-SPI.bin`, `loader.dtb` and `resolved.config`. The script pins U-Boot v2026.01, BL31 and DDR initialization by SHA-256, then applies [c1.config](c1.config) and [loader.dtsi](loader.dtsi). The [build hashes](SPI-SHA256SUMS) use Debian 13 with GCC 14.2. Install build-essential, curl, gcc-aarch64-linux-gnu, python3-dev, python3-pyelftools, python3-setuptools, flex, bison, swig, openssl, libssl-dev, libgnutls28-dev, device-tree-compiler and u-boot-tools. Write the loader at offset zero. Preserve the two 64 KiB environment sectors at 0xf00000 and 0xf10000 when replacing it.
2. Build arm64 Linux v7.1 with RK3588 clocks, regulator drivers, pinctrl, SDHCI, MMC, SFC/MTD, PCIe, the NVMe host driver, GPT and ext4 built in. The boot script uses a raw Image without an initrd. Enable CPU frequency scaling with performance and schedutil, all RK3588 thermal zones, ZRAM/zstd, USB host and gadget, CDC ACM, IWLWIFI, BT_USB, R8169, DRM Rockchip, Panthor, fan tach support on the MCU, networking and dm-verity. Install firmware and kernel modules into the rootfs. Use matching [Mesa Panfrost/PanVK](https://docs.mesa3d.org/drivers/panfrost.html) userspace. The NPU needs its own compatible driver/runtime.
3. Prepare a clean Debian 13 arm64 root with systemd, main and non-free-firmware repositories, a user account for the desktop and no persistent hardware-specific mounts. Add the kernel at /boot/Image and your public signing CA at /etc/rauc/release.pem. Do not include the private key. In a disposable arm64 chroot with package service starts inhibited, run `OS/install` from a mounted copy of Quantz_C1. Seal machine IDs and host keys per unit. The installer enables XFCE, Mesa, networking, 50% ZRAM, security updates, the local controller and A/B boot checks.
4. On a Linux build host with util-linux, coreutils and e2fsprogs run `sudo Factory/image.sh ROOTFS NEW.img`. Provide space for a 28 GiB image and temporary files. The GPT has 32 MiB of free space at the front, a 64 MiB script partition, two 10 GiB root slots and a separate data partition. Slot root, kernel and device tree travel together. The script makes a new regular file. Flash it with the fixture's imaging utility, then compare the readback hash. Use a single attached C1 system disk so GPT labels are unique.
5. Load the board-specific SPI image using the [FriendlyElec recovery procedure](https://wiki.friendlyelec.com/wiki/index.php/CM3588_NAS_Kit). Enter MaskROM with SW3 and reset, power from J5 and connect the PC to J3. Check USB enumeration and select the fixture's exact target. The early bootloader and the RAUC script have different jobs. Copying boot.scr alone cannot start an empty device.
6. Set U-Boot variables `c1_bus` and `c1_unit` to the selected storage. The starting combinations are mmc 0 for eMMC, mmc 1 for SD and nvme 0 for the SSD. Confirm enumeration at the serial console before saving. Test `saveenv` and the two /dev/c1-env links independently. The watchdog must also cover early boot hangs, using the RK3588 hardware watchdog through U-Boot and Linux handoff before the MCU heartbeat takes over.

## RP2040

Install [CircuitPython 10 for Seeed XIAO RP2040](https://circuitpython.org/board/seeeduino_xiao_rp2040/) via BOOTSEL. With the internal USB harness unplugged, copy policy.py and code.py from Firmware to CIRCUITPY, then boot.py last. Eject the volume, reset, reconnect the harness and check the CDC data device. Ground D7 during a supervisor reset to bring CIRCUITPY back for maintenance. Do not leave that strap fitted for field use.

The control link is newline-delimited JSON at two-second intervals. The fan defaults to full speed on missing sensor data, a five-second stall or an eight-second heartbeat gap. Linux arms the host watchdog after 45 seconds. A 90-second timeout pulses reset once. A disarming frame is needed before the next restart. An intentional system shutdown disarms the supervisor.

## First boot and service

- Read `sudo c1-service card` locally at the fixture. Record the per-device serial, Wi-Fi QR, certificate fingerprint and access key for its owner. Keep credentials out of git and public logs. Join the setup network, check the fingerprint and open **https://10.42.0.1:8443**. After connecting the unit to Wi-Fi, use **https://quantz-c1.local:8443**. Give each unit a unique hostname when bringing up multiple boards.
- The dashboard displays three policy groups, temperature, input power and RPM. Power targeting adjusts CPU clocks. The input protection circuit remains responsible for electrical limits. Docker installation uses the configured Debian archive and requires internet access.
- Make a new 10 GiB ext4 slot image from the prepared release root, then run `Factory/bundle.sh ROOT.ext4 1.0.1 SIGNER.pem KEY.pem NEW.raucb` on a signing host. Use a protected key path. From the device console run `sudo c1-service update /media/usb/NEW.raucb` and reboot. [RAUC](https://rauc.readthedocs.io/en/stable/integration.html) validates the signed bundle and writes the inactive slot. The script decrements the selected slot's remaining boots before loading. Health confirmation marks the slot good after startup. Each slot has three tries. Exhaustion requests USB recovery. Signed updates alone do not enforce secure boot.
- For a settings reset use `sudo c1-service reset-settings UNIT_ID RESET`. This clears C1 Wi-Fi client profiles and tuning, preserving the setup card and home data. For a full factory reset use the original image through USB recovery, which overwrites user data and generates a new setup card. Back up the unit first.
- From an independent rescue system use `sudo c1-service migrate /dev/mmcblkN /dev/nvmeNn1 SSD_SERIAL` for a removable C1 SD card and blank SSD. Use actual device names from `lsblk`. Both must be offline, with 512-byte logical sectors. The tool copies the full card, compares bytes and relocates the GPT backup. Remove the source and select NVMe in U-Boot. For soldered eMMC, provision the SSD independently to avoid duplicate partition IDs.

## Acceptance runs

Use a Gen3 x4 reference drive, 2.5 GbE peer, both HDMI monitors, Bluetooth device and wireless access point. Run `Factory/check.sh` after the first 90 seconds. Exercise both stacked USB pairs simultaneously with the data port. Measure the 15 V bus and ripple, check RTC retention, confirm a clean power-button shutdown and repeat the update test with interrupted power at each stage. Check RF throughput with the case closed.

Run `python3 Tests/sustain.py --output pi.json` on a stock four-core Pi 5. Transfer that file and run `python3 Tests/sustain.py --baseline pi.json --output c1.json` on C1. Match ambient temperature, software and duration. Each process pins to one available CPU. Inspect median throughput, per-core rates, temperature, cap and the ratio of final to initial throughput. This tests compression only. Compare kernel build times, sustained storage and simultaneous network traffic separately.

## Comparing M1 and C1 energy

Choose one job that both boards can complete with identical output. Use the same calibrated inline meter at each board's external DC input. Disconnect other sources of power. Include the fan and any peripherals needed for the job in the measurement. Keep the ambient conditions and workload the same.

Log a CSV per board with the header `seconds,volts,amps`. Trim each trace to the start and completion of the same amount of work, even if durations differ. Sample at 10 Hz or faster. For a job that completes 1000 records on each board, run the following from Quantz_C1.

```sh
python3 Tests/compare_energy.py m1.csv c1.csv --work-units 1000
```

A C1 efficiency ratio of 1 means equal useful work per joule. A value above 1 means the C1 used less energy to finish the job. The speed and mean power ratios are independent. The script rejects negative current, missing values, timestamp reversals and gaps over 250 ms by default.

The C1 dashboard integrates the internal 15 V rail. The counter starts with the controller and excludes sensor outages. The compression test estimates MiB per joule from continuous counter intervals of at least ten seconds. This internal measurement omits losses upstream of the shunt. Use the external traces for cross-board comparisons.
