# Quantz Studio

Quantz Studio is the desktop workspace for finding, monitoring, naming and working with Quantz M1 and C1 boards. It brings the board list, live C1 telemetry, M1 USB console, code editor, HTML preview and C1 display publishing into one application.

## Downloads

| Platform | Download | Package contents |
|---|---|---|
| Windows 10 and later, x86_64 | [QuantzStudio.exe](downloads/QuantzStudio.exe) | Portable application. The native window uses Microsoft Edge WebView2. |
| macOS 12 and later, Apple silicon | [QuantzStudio-macOS-arm64.zip](downloads/QuantzStudio-macOS-arm64.zip) | Finder launchable `Quantz Studio (arm64).app`. |
| macOS 12 and later, Intel | [QuantzStudio-macOS-amd64.zip](downloads/QuantzStudio-macOS-amd64.zip) | Finder launchable `Quantz Studio (amd64).app`. |
| Linux x86_64 | [QuantzStudio-linux-amd64.tar.gz](downloads/QuantzStudio-linux-amd64.tar.gz) | Standalone binary, desktop launcher template and per-user installer. |
| Linux ARM64 | [QuantzStudio-linux-arm64.tar.gz](downloads/QuantzStudio-linux-arm64.tar.gz) | Standalone binary, desktop launcher template and per-user installer. |

See [release notes and setup](NOTES.md) and [SHA-256 checksums](SHA256SUMS). Extract the appropriate archive before opening its application. For Linux, run `./install-linux.sh` from the extracted directory. That installs the executable to `~/.local/bin` and adds a Quantz Studio item to the current user's desktop application menu.

On Windows, run the `.exe`. On macOS, extract the ZIP and open the `.app` in Finder. On Linux, select Quantz Studio from the application menu or start `quantzstudio` in a terminal. Windows and macOS use native application windows. Linux opens the local workspace in the system default browser, while the background desktop process manages device discovery and connections. Close the application window, or stop the Linux process with Ctrl+C, when finished.

## At a glance

- Discover M1 boards on USB and C1 boards advertising Quantz on the local network.
- Keep 30 boards in the standard workspace. Turn on Farm Mode for a 100-board workspace.
- Search the board list by name, model, serial or network address. Filter by model and online state.
- Rename boards, keep C1 access keys in the operating system credential store, change the refresh interval, and remove saved boards.
- See C1 processor temperature, processor utilization, memory use, data-volume use, fan speed, fan duty, heatsink temperature, input voltage, input power and CPU frequency settings.
- Open an M1 over its USB serial console for identity, storage, firmware version, clock, active slot, radio status and supported Bluetooth controls.
- Edit and save projects, preview HTML locally, select a connected C1, and publish or retrieve the HTML display.
- Create clocks, telemetry panels and simple announcement screens from the included templates.

## Finding and pairing boards

The workspace scans USB serial devices for the M1 console interface. The M1 uses USB J1 at 115200 baud. The user interface offers the device when it is enumerated. Close other applications using J1 before pairing or reading the console. During console operations, Studio confirms the M1 identity again so that a different board connected to the same port is not silently substituted.

C1 boards announce the `_quantz._tcp.local` service through Bonjour or Avahi on the local network. Discovery works across network interfaces that pass local multicast DNS traffic. A board can also be paired by entering its IP address or `.local` host name. For a direct first connection, connect the computer to the C1 setup network and use the address shown by the board.

C1 pairing uses the address, SHA-256 certificate fingerprint and access key displayed by `sudo c1-service card` on the C1. Studio compares the presented certificate fingerprint with the setup-card fingerprint before it sends the access key. Pairing queries the board status and checks for a C1 settings object. M1 pairing instead confirms the serial identity from its console. A paired board appears in the board list and can be opened for details.

When a C1 is paired, its key can be saved in the operating system credential service. The Windows package uses Windows Credential Manager. The macOS builds use Keychain. The Linux build uses the desktop Secret Service when available. Board names, workspace preferences and remembered-board records are stored in the user configuration directory. Studio project files are saved under `Documents/Quantz Studio`.

## Board workspace and Farm Mode

The board workspace contains a searchable list with online or offline status, model, temperature, processor load, memory use and storage use. The summary cards show the online and offline totals, highest available processor temperature and sum of available measured input power. Select any row to open the board detail view. A board that has not returned a recent reading is shown as offline. The details show when its last sample arrived.

The refresh interval is adjustable from 2 to 60 seconds. The interface offers 2, 3, 5, 10, 15, 30 and 60 second settings. Device discovery repeats during normal operation. Each board has its own detail page, rename action and remove action. Removing a remembered C1 also deletes its saved credential.

The standard board limit is 30. Farm Mode raises the workspace limit to 100 and is saved with preferences. You can turn Farm Mode off after the workspace has 30 or fewer boards. The application limits simultaneous device requests and maintains individual board status so a slow or unreachable board does not replace data from other boards. Search and model or online-state filters remain available as the list grows.

## C1 live data and controls

The C1 device manager provides a local HTTPS status endpoint. Studio polls it with the C1 access key and the pinned certificate. The C1 combines the system CPU thermal-zone reading with Linux processor, memory and filesystem counters. These provide the following readings where the board exposes the corresponding sensor or interface.

| Reading | Source in the C1 status |
|---|---|
| CPU temperature | Highest matching SoC, package, CPU, big-core or little-core thermal zone. |
| CPU utilization | Change in Linux `/proc/stat` counters between samples. |
| Memory utilization | Used memory derived from `/proc/meminfo` and `MemAvailable`. |
| Data storage utilization | Used space on `/persist`. |
| CPU policies | Online cores, current frequency, frequency ceiling and active governor for each frequency policy. |
| Cooling | Controller fan duty, tachometer RPM, heatsink thermistor temperature and fan-stall indication. |
| Power | Input watts from the controller's INA226 voltage and current samples. |
| Board identity | C1 model, persistent serial number and saved board name. |

The C1 detail view includes a CPU temperature and load history chart using recent samples. The board-controls dialog can change the supported C1 profile, minimum fan duty, power budget and auxiliary PWM frequency and duty. Profiles are `adaptive`, `multicore`, `balanced` and `quiet`. The C1 controller validates settings and stores them in its persistent settings file.

Use the C1's board name action to set a name of up to 48 characters. With the Studio service installed, the name is saved on the C1 and displayed by future connections from the workspace. The C1 also makes its display project available for readback and accepts a new HTML display from the editor.

## M1 USB console

The M1 board details include a USB console for reading supported firmware commands. Studio validates the board serial before issuing the selected command and opens the port at 115200 baud. Available shortcuts include:

| Shortcut | M1 console command | Information or action |
|---|---|---|
| Version | `version` | M1 firmware and FreeRTOS version string. |
| Clock | `clock` | Read the real-time clock. |
| Storage | `storage` | Read onboard NAND capacity in 512-byte sectors. |
| Active slot | `slot` | Read application address, generation and trial or confirmed state. |
| Radio status | `status` | Query the connected radio module for current radio status. |
| Sync UTC | `clock YYYYMMDDhhmmss` | Set the M1 clock from the current computer's UTC clock. |
| Bluetooth | `ble on`, `ble off`, `ble read` | Start or stop advertising, or read the latest received BLE mailbox value. |
| Identity | `id` | Read the M1's unique board identifier. |

The M1 firmware answers these commands over its USB console. Studio displays the values exposed by the M1 command set. The M1 console does not expose the C1 CPU thermal, fan or power meter fields, so the dashboard leaves those C1-specific measurements blank for an M1.

## Code editor and projects

The Code editor has a source pane and a live preview pane. HTML and Python files receive language-aware editing support. Other supported file formats are available as text. The editor provides syntax highlighting, line numbers, bracket matching, indentation and line wrapping. Use **Run** to render HTML in the preview pane. `Ctrl+S` on Windows or Linux and `Command+S` on macOS save the current project.

Projects are local text files in `Documents/Quantz Studio`. The editor can create projects from templates, list and open saved files, edit their names, and save changes. Supported suffixes are `.html`, `.py`, `.js`, `.css`, `.json`, `.c`, `.cpp` and `.txt`. The workspace file interface caps individual project files at 64 KiB and writes changes through an atomic temporary file replacement. Existing files must be opened before replacement, which prevents choosing Save on an existing name from silently overwriting it.

The included examples are:

- **`workbench.html`** — a local clock and date, updated once per second.
- **`telemetry.html`** — a live board screen with name, CPU temperature, CPU load, memory, storage and input power fields.
- **`message.html`** — a simple text announcement screen to customize in the editor.
- **`script.py`** — a Python starter file for editing and saving alongside the display projects. The current Run and board-display features execute HTML screens, not Python scripts.

### Live display preview

The HTML preview runs locally inside a restricted frame. Select a board from the display target menu. For an M1, available readings are shown in local preview where the M1 command set provides them. For an online C1 with the Studio service installed, the preview sends the most recent C1 status to the frame as a `message` event. The `telemetry.html` example listens for that event and updates its fields.

A local preview can be used without connecting a board. In that case, the telemetry example shows its empty-state values until a live sample is available. The preview updates when new status samples arrive.

### C1 display publishing

For an online C1, choose its name as the editor's output target and select **Send to C1**. Studio stores the HTML source on the C1. Open **Quantz Display** from the C1 desktop applications menu to show the published screen on the C1's attached monitor. The display page runs the published project in a sandboxed frame and refreshes board metrics from the local C1 controller.

Use **Read C1 screen** to retrieve the HTML currently stored on the selected C1 into the editor. **Clear screen** removes it and returns the display page to its waiting state. Studio validates the target, checks that the C1 is online and that its controller reports the display capability, and limits the published HTML source to 64 KiB.

## Security and local storage

The desktop service binds its HTTP listener to an ephemeral port on IPv4 loopback. It generates a random per-launch session value and the UI sends it with each local API request. The local service rejects browser requests with a different host header or session value. The app does not expose its desktop API on the LAN.

C1 operations use HTTPS on port 8443 with the board access key. Studio pins the C1 certificate using the SHA-256 fingerprint provided during pairing, restricts `.local` hostnames and IP input, rejects HTTP redirects and caps response sizes. The access key is not placed in the board-list settings file. If **Remember** is selected, the operating system credential service stores it against the C1 identity. Removing the board deletes the remembered entry.

HTML preview is sandboxed and uses a restrictive Content Security Policy. The C1 display page uses a sandboxed frame for published HTML. Project files remain in the user's workspace folder. Linux creates its desktop launcher under `~/.local/share/applications` and installs the executable to `~/.local/bin`.

## Responsive layout

The interface supports desktop and compact windows. The board list, settings, pairing dialogs, editor and previews adapt to narrower widths. The editor and preview are side by side in wider windows and can use the preview-focused display view. The Windows and macOS windows have a minimum size of 820 × 580 CSS pixels.

## Linux desktop integration

Linux launches the same embedded application interface in the default browser. The standalone process runs the loopback device API while the browser displays the workspace. The desktop launcher is installed per user; no root installation is needed. If `xdg-open` is missing, the program tries `gio open`. If neither is available, it prints the local address for opening in a browser. Keep the process running while using Studio, and close it with Ctrl+C when finished.

Linux packages are provided for x86_64 and ARM64. USB enumeration uses the M1 console's USB VID `CAFE` and PID `4001`. Network discovery uses local multicast DNS. Linux credential storage uses the system Secret Service provided by a desktop keyring when one is available.

## Build from source

The desktop application is written in Go. The user interface is JavaScript and CSS, bundled into the application binary at build time. The editor uses CodeMirror 6, including HTML and Python language support. Desktop windows use WebView2 on Windows and WKWebView on macOS. Linux uses the user's default browser.

Requirements are Go 1.26 or newer, Node.js and npm. To rebuild the interface and Linux application on Linux:

```sh
npm ci
npm run build
go build -trimpath -ldflags='-s -w' -o downloads/QuantzStudio .
```

To cross-compile Windows x86_64 from a supported Go host:

```sh
GOOS=windows GOARCH=amd64 go build -trimpath -ldflags='-s -w -H=windowsgui' -o downloads/QuantzStudio.exe .
```

To compile the macOS applications, use the matching Darwin target on a supported Go host. The App Store bundles and ZIP assembly are under `downloads`. Recalculate published artifact digests with:

```sh
sha256sum downloads/QuantzStudio.exe downloads/QuantzStudio-macOS-arm64.zip downloads/QuantzStudio-macOS-amd64.zip downloads/QuantzStudio-linux-amd64.tar.gz downloads/QuantzStudio-linux-arm64.tar.gz > SHA256SUMS
```

## Repository contents

```text
QuantzStudio/
├── downloads/       Windows, macOS and Linux builds
├── web/             Embedded responsive application UI
├── examples.js      Starter display and script templates
├── main.go          Device state, projects, settings and local API
├── network.go       C1 discovery, certificate pinning and HTTPS client
├── usb.go           M1 USB console commands and identity checks
├── ports.go         Linux and Windows M1 port detection
├── ports_darwin.go  macOS USB interface detection
├── ui_windows.go    Native Windows WebView2 window
├── ui_darwin.go     Native macOS WKWebView window
└── ui_linux.go      Default-browser Linux desktop launch
```

The C1 side of display publishing is implemented in [`Quantz_C1/OS/c1.py`](../Quantz_C1/OS/c1.py). The browser display page, Avahi service record, application menu entry and installation helper are in [`Quantz_C1/OS`](../Quantz_C1/OS/).
