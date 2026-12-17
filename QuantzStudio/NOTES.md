# Quantz Studio 1.0.0

Quantz Studio discovers Quantz boards over USB and the local network, displays live C1 readings, renames boards, supports the 30-board workspace and optional 100-board Farm Mode, edits and previews HTML, and sends custom displays to a C1.

## Downloads

- Windows 10 or later: [QuantzStudio.exe](downloads/QuantzStudio.exe). Double-click to launch. Microsoft Edge WebView2 is used for the native window.
- Mac with Apple silicon: [QuantzStudio-macOS-arm64.zip](downloads/QuantzStudio-macOS-arm64.zip). Expand the ZIP, then double-click **Quantz Studio (arm64).app**.
- Mac with Intel: [QuantzStudio-macOS-amd64.zip](downloads/QuantzStudio-macOS-amd64.zip). Expand the ZIP, then double-click **Quantz Studio (amd64).app**.

On macOS, connect an M1 using USB J1 at 115200 baud. Close any other serial console connected to J1. To pair a C1, use the address, SHA-256 fingerprint and access key shown by `sudo c1-service card` on the board. Connect the computer and C1 to the same local network, or enter the C1 setup address.

Board names and preferences live in the user's Quantz Studio settings folder. C1 access keys are stored in the operating system credential store. Projects are saved under `Documents/Quantz Studio`.

The Mac downloads are app bundles packaged as ZIP files, ready to extract into Finder. The Windows download is a portable executable.

- Linux x86_64: [QuantzStudio-linux-amd64.tar.gz](downloads/QuantzStudio-linux-amd64.tar.gz). Extract the archive and run `./install-linux.sh`. Launch **Quantz Studio** from the desktop app menu. It opens in the default browser and keeps the local device service running until you close its terminal process.

Linux uses the system's default web browser. The desktop app launcher runs the standalone Linux executable and registers the application menu entry for your user account.
