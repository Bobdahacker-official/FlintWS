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
