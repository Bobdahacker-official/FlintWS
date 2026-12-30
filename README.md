# Quantz Linux

[Open the live builder](https://quantz-linux.vercel.app) • [Alpine Linux](https://alpinelinux.org/)

Create an x86-64 live CD in a browser. Select a starter or import a JSON recipe, customize it, then choose Build ISO. Use Glacier for an offline console. The other presets require wired DHCP and access to Alpine package mirrors during each boot. Allow 4–8 GiB RAM for desktops. Boot with a virtual optical drive in an isolated VM. The local root login has an empty password. Changes are temporary.

## Implementation

The Vite build downloads Alpine Virtual 3.22.8 and verifies SHA-256. The browser rechecks the digest before writing a gzip tar overlay into reserved padding and adding its ISO9660/Rock Ridge directory entry. The original kernel, boot loaders and APKs remain unchanged. Layout offsets are specific to this release. Reinspect the filesystem before changing the checksum or base version.

Inspect /etc/quantz.json and /var/log/quantz.log inside the VM. Desktop sessions are provisioned through OpenRC, APK and LightDM. A downloaded ISO contains the recipe including its description. Keep sensitive data out of recipes.

## Development

Use Node 24+, npm ci, npm test, npm run build and npx vite preview. Set LOCAL_ISO to a local copy of the pinned image to build offline. Run npm run boot with GNU timeout and qemu-system-x86_64 installed. It adds serial output to a test copy and checks the guest hostname and login prompt. Run npm run smoke against the preview with Chromium at /usr/bin/chromium.

Deploy the quantz-linux branch with Vercel's Vite preset and attach a private Blob store for /api/state. The server reads BLOB_READ_WRITE_TOKEN from the deployment environment. Keep the token server-side. Plain Vite preview serves only the client. Accounts use scrypt and seven-day HttpOnly cookies. Library saves retain the latest 30 versions. Each account has one public recipe. The current gallery fetches up to 60 entries.

Alpine source packages and licenses are available via https://gitlab.alpinelinux.org/alpine/aports and https://pkgs.alpinelinux.org/.

## Browser console

Choose Boot in browser to assemble an Alpine x86 companion ISO from the active recipe. The v86 emulator uses 512 MiB RAM and loads the pinned x86 kernel and initramfs directly with that ISO attached. Its console has no external network or writable hard disk. Use the offline Glacier preset for the fastest start. Click the screen to type. Closing the window destroys guest memory. The dialog can also download the matching x86 ISO. The standard download stays x86-64.

For offline builds supply both LOCAL_ISO and LOCAL_X86. To test in Chromium run node vm-test.mjs against a running preview. The emulator is [v86](https://github.com/copy/v86) (BSD-2-Clause, see /v86-license.txt). Firmware images come from the [v86 BIOS directory](https://github.com/copy/v86/tree/master/bios), including [SeaBIOS](https://www.seabios.org/) and VGA firmware.

## Permanent installation

Attach an empty virtual disk of at least 8 GiB, connect wired networking and boot the live image. Log in as root, run quantz-install, review the device list and type the target name. The installer asks for an exact erase phrase and a root password before Alpine setup-disk formats the entire selected disk in sys mode. Cancel at the target prompt to leave disks untouched. Eject the ISO after shutdown. Never select a disk containing data you need.

## Custom images

Builder supports individual and bulk package selections from a snapshot of the Alpine 3.22 x86-64 main and community indexes. The list contains direct package names. Use Package manifest in Advanced to export direct dependencies. Availability may differ on 32-bit x86.

Custom combines a window manager, terminal, optional panel and file manager. Other session controls include GTK styling, keyboard layout, login behavior and startup applications. For video playback choose Loop video and attach a lowercase .mp4, .mkv, .mov or .webm file. MPV loops the first matching file in filename order. GTK settings depend on the desktop's settings manager.

Attached files are local and excluded from the recipe. Every downloaded ISO includes the attachments, so treat the ISO as private when appropriate. Signed APK attachments are installed with normal Alpine verification. They must target the selected architecture, and dependencies may require network access. The media archive is part of the ISO9660 filesystem. The browser relocates the backup GPT and recalculates both partition-table checksums. The console preview mounts the x86 ISO and reads media without launching desktop services.

Use npm run test:builder to generate and inspect a custom image against a running preview. For x86-64, the UI links to the separate [QEMU-WASM Studio](https://geofss.github.io/qemu-WASM/) browser app. Choose the file there manually. No automatic file transfer occurs.
