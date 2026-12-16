"""Seal a fresh local build. Distribute images together with this manifest."""
from pathlib import Path
import hashlib
import subprocess
import sys
from bundle import bundle

root = Path(__file__).resolve().parent
images = root / "images"
(images / "radio.py").write_bytes(bundle())
names = ("boot.bin", "quantz-f.bin", "quantz-f.hex", "slot-a.bin", "slot-b.bin", "radio.py", "xiao-c3-factory.bin")
manifest = "".join(hashlib.sha256((images / n).read_bytes()).hexdigest()+"  "+n+"\n" for n in names)
(images / "SHA256SUMS").write_text(manifest)
subprocess.run([sys.executable, str(root / "program.py")], check=True)
