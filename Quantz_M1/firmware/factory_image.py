"""Build the initial confirmed slot and immutable first-stage loader image."""
from pathlib import Path
import struct
import zlib

A, B, SIZE = 0x08020000, 0x08120000, 0x20000
IMAGES = Path(__file__).resolve().parent / "images"


def vectors(data, base):
    table = struct.unpack_from("<118I", data)
    handlers = [table[i] for i in (1, 11, 14, 15, 53, 93, 117)]
    if (table[0] != 0x20020000 or len(set(handlers)) != len(handlers)
            or len(data) > SIZE-96 or any(not x & 1 or not base <= x < base+len(data) for x in handlers)):
        raise ValueError("Bad application vectors or slot size")


def compose():
    boot = (IMAGES / "boot.bin").read_bytes()
    app = (IMAGES / "slot-a.bin").read_bytes()
    vectors(app, A)
    sp, entry = struct.unpack_from("<II", boot)
    if sp != 0x20020000 or len(boot)>SIZE or not 0x08000000 <= entry < 0x08000000+len(boot):
        raise ValueError("Bad bootloader")
    header = struct.pack("<8I", 0x464D3151, A, len(app), zlib.crc32(app), 1, 0xfffffffe, 0, 0)
    return (boot.ljust(SIZE,b"\xff") + app.ljust(SIZE-96,b"\xff") + header +
            struct.pack("<I28xI28x", 0x74726961, 0x6f6b6179))


if __name__ == "__main__":
    (IMAGES / "quantz-f.bin").write_bytes(compose())
