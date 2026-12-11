"""Stream a Linux newc archive with guest ownership, without host root."""
from pathlib import Path
import os
import shutil
import stat
import sys

root = Path(sys.argv[1])
output = sys.stdout.buffer


def pad(length):
    output.write(b"\0" * (-length % 4))


def entry(name, inode, mode, size, timestamp=0, uid=0, gid=0, device=(0, 0)):
    encoded = os.fsencode(name) + b"\0"
    major, minor = device
    fields = (inode, mode, uid, gid, 1, timestamp, size, 0, 0, major, minor,
              len(encoded), 0)
    output.write(b"070701" + "".join(f"{n:08x}" for n in fields).encode("ascii"))
    output.write(encoded)
    pad(110 + len(encoded))


inode = 1
for path in sorted(root.rglob("*")):
    name = path.relative_to(root).as_posix()
    info = path.lstat()
    mode = info.st_mode
    payload = os.fsencode(os.readlink(path)) if stat.S_ISLNK(mode) else b""
    size = info.st_size if stat.S_ISREG(mode) else len(payload)
    uid = gid = 1000 if name == "home/guest" else 0
    entry(name, inode, mode, size, int(info.st_mtime), uid, gid)
    if stat.S_ISREG(mode):
        with path.open("rb") as contents:
            shutil.copyfileobj(contents, output)
    elif payload:
        output.write(payload)
    pad(size)
    inode += 1

for name, major, minor in (("dev/console", 5, 1), ("dev/null", 1, 3)):
    entry(name, inode, stat.S_IFCHR | 0o600, 0, device=(major, minor))
    inode += 1
entry("TRAILER!!!", 0, 0, 0)
