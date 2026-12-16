"""Convert Quantz box VRML into coloured STEP for KiCad's solid exporter."""
from pathlib import Path
import re
import subprocess
import tempfile
import cadquery as cq

here = Path(__file__).resolve().parent
project = here.parent
with tempfile.TemporaryDirectory() as scratch:
    work = Path(scratch)
    (work / "models").mkdir()
    board = project / "quantz_m1.kicad_pcb"
    (work / board.name).write_text(board.read_text().replace("${KIPRJMOD}", str(work)).replace(".wrl\"", ".step\""))
    for source in (project / "models").glob("*.wrl"):
        assembly = cq.Assembly(name=source.stem)
        for line in source.read_text().splitlines():
            if not line.startswith("Shape"):
                continue
            rgb = re.search(r"diffuseColor (.*?) specularColor", line).group(1)
            coords = re.search(r"point \[ (.*?) \]", line).group(1)
            points = [[float(v)*2.54 for v in triple.split()] for triple in coords.split(",")]
            lower = [min(axis) for axis in zip(*points)]
            upper = [max(axis) for axis in zip(*points)]
            spans = [hi-lo for lo, hi in zip(lower, upper)]
            block = cq.Solid.makeBox(*spans, cq.Vector(*lower))
            assembly.add(block, color=cq.Color(*map(float, rgb.split())))
        assembly.save(str(work / "models" / (source.stem + ".step")))
    for fmt in ("glb", "step"):
        subprocess.run(["kicad-cli", "pcb", "export", fmt, "--force", "--user-origin", "0x0mm",
                        "-o", str(here / ("board." + fmt)), str(work / board.name)], check=True)
