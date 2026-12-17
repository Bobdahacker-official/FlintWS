# Quantz Studio

**[Windows app](downloads/QuantzStudio.exe)** · [Mac app for Apple silicon](downloads/QuantzStudio-macOS-arm64.zip) · [Mac app for Intel](downloads/QuantzStudio-macOS-amd64.zip) · [Linux x86_64](downloads/QuantzStudio-linux-amd64.tar.gz) · [Linux ARM64](downloads/QuantzStudio-linux-arm64.tar.gz) · [Release notes and setup](NOTES.md) · [SHA-256 checksums](SHA256SUMS)

The Mac downloads contain Finder launchable `.app` bundles. The Windows download is a portable `.exe`. Linux includes an app menu launcher and setup script.

The native desktop app discovers M1 boards on USB and C1 boards over local DNS-SD. It includes board monitoring and naming, a code editor and HTML preview, a 30-board workspace, 100-board Farm Mode, custom C1 display publishing, and the M1 USB console.

Source code and frontend dependencies are in this directory. Build the web interface with `npm ci && npm run build`. Build desktop binaries with Go 1.26 or newer.
