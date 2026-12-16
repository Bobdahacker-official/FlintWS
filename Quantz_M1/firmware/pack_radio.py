"""Compose ESP32-C3 MicroPython and the auto-mounted 2 MiB LittleFS partition."""
import hashlib
from pathlib import Path
import struct
import sys
from urllib.request import urlopen

from littlefs import LittleFS, UserContext

base = Path(__file__).resolve().parent
url = "https://micropython.org/resources/firmware/ESP32_GENERIC_C3-20251209-v1.27.0.bin"
digest = "41388c500efaed40ca912e4917421f3fc44a99b708dcb4f68f0892df0425ecf4"
if len(sys.argv) == 2:
    firmware = Path(sys.argv[1]).read_bytes()
else:
    with urlopen(url, timeout=60) as response:
        firmware = response.read()
if hashlib.sha256(firmware).hexdigest() != digest:
    raise ValueError("Unexpected MicroPython image")
# v1.27.0 ports/esp32/main.c registers the remaining flash as vfs on boot.
magic, kind, subtype, address, length = struct.unpack_from("<HBBII", firmware, 0x8040)
assert (magic, kind, subtype, address, length) == (0x50AA, 0, 0, 0x10000, 0x1F0000)
start = address + length
assert len(firmware) <= start
config = dict(block_size=4096, block_count=512, disk_version=0x00020000)
fs = LittleFS(**config)
from bundle import bundle
files = {"main.py": (base / "radio/loader.py").read_bytes(), "radio_a.py": bundle(), "active": b"a"}
for name, data in files.items():
    with fs.open(name, "wb") as dest:
        dest.write(data)
fs.unmount()
image = firmware.ljust(start, b"\xff") + bytes(fs.context.buffer)
assert len(image) == 4 * 1024 * 1024
test = LittleFS(context=UserContext(buffer=bytearray(image[start:])), mount=False, **config)
test.mount()
for name, data in files.items():
    with test.open(name, "rb") as src:
        assert src.read() == data
test.unmount()
output = base / "images/xiao-c3-factory.bin"
output.parent.mkdir(exist_ok=True)
output.write_bytes(image)
print(output.name, len(image), hashlib.sha256(image).hexdigest())
