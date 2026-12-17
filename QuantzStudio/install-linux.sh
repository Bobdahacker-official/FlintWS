#!/bin/sh
set -eu
base=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
install -m 755 "$base/QuantzStudio" "$HOME/.local/bin/quantzstudio"
sed "s|@HOME@|$HOME|g" "$base/quantzstudio.desktop.in" > "$HOME/.local/share/applications/quantzstudio.desktop"
chmod 644 "$HOME/.local/share/applications/quantzstudio.desktop"
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
fi
printf 'Installed Quantz Studio. Launch it from your desktop app menu.\n'
