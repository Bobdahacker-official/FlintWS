"""Fetch just the DTS include closure from a pinned mainline Linux release."""

from pathlib import Path
import re, sys, urllib.request

root = Path(sys.argv[1])
dts = Path("arch/arm64/boot/dts/rockchip")
seen = set()


def get(path):
    if path in seen:
        return
    seen.add(path)
    out = root / path
    out.parent.mkdir(parents=True, exist_ok=True)
    if not out.exists():
        url = f"https://raw.githubusercontent.com/torvalds/linux/v7.1/{path}"
        with urllib.request.urlopen(url, timeout=30) as response:
            data = response.read()
        out.write_bytes(data)
    if out.read_text().strip() == "../../uapi/linux/input-event-codes.h":
        target = Path("include/uapi/linux/input-event-codes.h")
        get(target)
        out.write_bytes((root / target).read_bytes())
    for delimiter, name in re.findall(
        r'^\s*#include\s*([<"])([^">]+)', out.read_text(), re.M
    ):
        get((Path("include") if delimiter == "<" else path.parent) / name)


get(dts / "rk3588-friendlyelec-cm3588-nas.dts")
print(f"Linux v7.1 • {len(seen)} files in {root}")
