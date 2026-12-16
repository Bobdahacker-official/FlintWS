"""Register the KiCad STEP assembly with both housing pieces and check interference."""
from pathlib import Path
import cadquery as cq

here = Path(__file__).resolve().parent
case = here.parent / "Case"
board = cq.importers.importStep(str(here / "board.step")).val().translate((0, 0, -1.6))
assembly = cq.Assembly(name="Quantz_M1_Rev_E")
assembly.add(board, name="PCB", color=cq.Color(.12,.15,.17))
bounds = board.BoundingBox()
print("Component extents (mm)", *(round(v,3) for v in (bounds.xmin,bounds.ymin,bounds.zmin,bounds.xmax,bounds.ymax,bounds.zmax)), flush=True)
assert abs(bounds.xmax - 99) < .1 and abs(bounds.ymin + 96) < .1
for name, rgb in (("tray", (.035,.055,.08)), ("lid", (.13,.18,.23))):
    shell = cq.importers.importStep(str(case / (name + ".step"))).val()
    assembly.add(shell, name=name, color=cq.Color(*rgb))
    # Boolean common against individual solids. Do not fuse the populated board.
    candidates = []
    for solid in board.Solids():
        bb = solid.BoundingBox()
        if name == "tray" and bb.zmin > -1.61:
            continue
        if name == "lid" and bb.zmax < 0:
            continue
        candidates.append(solid)
    collisions = []
    for solid in candidates:
        common = shell.intersect(solid)
        if common.Volume() > 1e-5:
            collisions.append((solid.Center().toTuple(), common.Volume()))
    print(name, len(candidates), "solids checked,", len(collisions), "intersections", collisions[:10], flush=True)
    if collisions:
        raise RuntimeError("Enclosure interference")
assembly.save(str(here / "Quantz-M1-Rev-E.step"))
