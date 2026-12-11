"""Lay out fixed challenge assets and a deterministic directory maze."""
from pathlib import Path
import random
import shutil
import sys

root, upstream = map(Path, sys.argv[1:])
rng = random.Random(2004)
names = ("Asda", "Walmart", "Target", "711", "Lidl", "Greggs", "Poundland",
         "Aldi", "Tesco", "Argos", "CrispBox", "OddTill", "Stockroom", "Aisle", "Biscuit")
locations = ("ddev", "dddoope", "opt", "usr/local", "srv", "var/spool")
preamble = "#!/bin/sh\n" + "#\n" * 16


def make_file(path, content, mode):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="ascii")
    path.chmod(mode)


for location in locations:
    for branch in range(16):
        path = root / location / f"{names[branch % len(names)]}{branch:02d}"
        for depth in range(9):
            path /= f"{rng.choice(names)}{rng.randrange(100):02d}"
            path.mkdir(parents=True, exist_ok=True)
            if depth in (4, 8) and branch % 3 == 0:
                name = "RootMaker.sh" if depth == 4 else f"{rng.choice(names)}.root"
                body = ("exec /usr/libexec/brute-control reboot\n"
                        if branch == 15 else "exit 0\n")
                make_file(path / name, preamble + body, 0o755)

make_file(root / "dddoope/lUnux/Walmart/Target/711/RootMaker.sh",
          preamble + 'exec /usr/libexec/brute-control activate "$1"\n', 0o755)
make_file(root / "ddev/Asda/Asda/RootLinuxxxMe/Linux/Ben.root",
          "#\n" * 17 + "BEN-CATALOGUE-2004\n", 0o444)

sources = {
    "dwm_6.5.orig.tar.gz": "opt/Lidl/Overflow/Greggs/Target/711/Stocktake/Aldi",
    "wpa_2.10.orig.tar.xz": "usr/local/Asda/Returns/Walmart/Tesco/Argos/ColdShelf/Lidl",
    "mpg123_1.32.10.orig.tar.xz": "var/spool/Greggs/Dispatch/Poundland/Target/Aldi/711/Argos",
}
for name, location in sources.items():
    target = root / location
    target.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(upstream / name, target / name)
