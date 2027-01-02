import gzip, json, io, os, sys, shutil
from pathlib import Path
from litemapy import BlockState, Region, Schematic
from nbtlib import File

ROOT = Path(__file__).resolve().parents[1]
registry = json.loads((ROOT / "scripts/blocks.json").read_text())
index = []


def put(x, y, z, name, **props):
    allowed, defaults = registry[name]
    state = defaults | props
    assert all(v in allowed[k] for k, v in state.items())
    grid[x, y, z] = BlockState("minecraft:" + name, **state)


def save(group, title, desc):
    size = [max(axis) + 1 for axis in zip(*grid)]
    region = Region(0, 0, 0, *size)
    for pos, state in grid.items():
        region[pos] = state
    s = Schematic(
        name=title,
        author="Fire",
        description=desc,
        regions={"Build": region},
        mc_version=4903,
        lm_version=6,
        lm_subversion=1,
    )
    s.created = s.modified = 1781611409000
    buf = io.BytesIO()
    File(s.to_nbt()).write(buf)
    path = Path("schematics", group, title + ".litematic")
    (ROOT / path).parent.mkdir(exist_ok=True, parents=True)
    (ROOT / path).write_bytes(gzip.compress(buf.getvalue(), mtime=0))
    index.append(
        dict(
            title=title,
            file=str(path),
            blocks=int(region.getblockcount()),
            dimensions=size,
            tags=["redstone", "observers", group, "26.2"],
            description=desc,
        )
    )
    grid.clear()


grid = {}
singles = "Bell,Iron Trapdoor,Oak Trapdoor,Copper Trapdoor,Oak Fence Gate,Piston,Sticky Piston,Dropper,Dispenser,Crafter,Note Block,Gold Glockenspiel".split(
    ","
)
pairs = [
    "Bell + Iron Trapdoor",
    "Bell + Fence Gate",
    "Bell + Piston",
    "Iron Trapdoor + Fence Gate",
    "Piston + Dropper",
    "Dual Bell",
    "Dual Iron Trapdoor",
    "Bell + Note Block",
]


def modular(title):
    outputs = [title[5:]] * 2 if title.startswith("Dual ") else title.split(" + ")
    y = int(title == "Gold Glockenspiel")
    start = len(outputs) - 1
    put(0, y, start, "observer", facing="south")
    put(0, y, start + 1, "observer", facing="north")
    for z, label in zip([start + 2, 0], outputs):
        name = label.lower().replace(" ", "_")
        if name in ("gold_glockenspiel", "note_block"):
            if y:
                put(0, 0, z, "gold_block")
            put(0, y, z, "note_block", instrument="bell" if y else "harp", note="24")
            put(0, y + 1, z, "air")
        elif "piston" in name:
            put(0, y, z, name, facing="south" if z else "north")
        else:
            put(0, y, z, "oak_fence_gate" if name == "fence_gate" else name)
    save(
        "modular",
        f"Annoying {title} Loop ({len(grid)} Blocks) with Observers",
        f"{title} on a facing observer pair. Place on a solid floor and keep output faces clear.",
    )


def supported(x, y, z, name, **state):
    put(x, y - 1, z, "smooth_stone")
    put(x, y, z, name, **state)


def wire(x, y, z, dirs, power=0, **extra):
    supported(
        x,
        y,
        z,
        "redstone_wire",
        power=str(power),
        **({k: "side" for k in dirs.split()} | extra),
    )


def tower(label, delay):
    for x in range(16):
        for z in range(16):
            put(x, 0, z, "polished_deepslate")
    put(0, 1, 6, "gold_block")
    put(0, 1, 7, "lever", facing="south")
    for z in range(2, 6):
        supported(0, 1, z, "repeater", facing="south")
    wire(0, 1, 1, "east south")
    for x in range(1, 14):
        sides = "west" + (" south" if x % 3 == 1 else "")
        wire(x, x, 1, sides, **({"east": "up"} if x < 13 else {}))
    for i, (base, tone, device) in enumerate(
        zip(
            ["gold_block", "emerald_block", "amethyst_block", "clay", "bone_block"],
            ["bell", "bit", "harp", "flute", "xylophone"],
            ["bell", "iron_trapdoor", "waxed_copper_trapdoor", "piston", "bell"],
        )
    ):
        y = 1 + i * 3
        for x in range(1, 15):
            for z in range(7, 13):
                put(x, y - 1, z, "polished_deepslate" if x % 4 else "sea_lantern")
        supported(y, y, 2, "repeater", facing="north")
        for x in range(min(y, 7), max(y, 7) + 1):
            dirs = []
            if x == y:
                dirs.append("north")
            if x == 7:
                dirs.append("south")
            if x < max(y, 7):
                dirs.append("east")
            if x > min(y, 7):
                dirs.append("west")
            wire(x, y, 3, " ".join(dirs))
        wire(7, y, 4, "north south")
        supported(7, y, 5, "repeater", facing="north")
        put(7, y, 6, "iron_block")
        # Adjacent towers have identical torch parity. Each ends below
        # the next lateral tap, leaving the repeater path unobstructed.
        x = [7, 5, 4, 3, 2][i]
        inverted = (y // 2) % 2
        put(x, 1, 6, base)
        put(x, 1, 7, "lever", facing="south", powered="false" if inverted else "true")
        for h in range(2, y + 1):
            if h % 2:
                put(x, h, 6, "iron_block")
            else:
                put(
                    x,
                    h,
                    6,
                    "redstone_torch",
                    lit="true" if (h // 2) % 2 == inverted else "false",
                )
        for rx in range(x + 1, 7):
            supported(rx, y, 6, "repeater", facing="west", powered="true")
        put(8, y, 6, "sticky_piston", extended="true", facing="east")
        put(9, y, 6, "piston_head", type="sticky", facing="east")
        put(10, y, 6, "observer", facing="south")
        put(9, y, 7, "observer", facing="north")
        if delay:
            supported(9, y, 5, "repeater", facing="south", delay=str(delay))
            supported(9, y, 8, "repeater", facing="north", delay=str(delay))
        z = 9 if delay else 5
        put(9, y - 1, z, base)
        put(9, y, z, "note_block", instrument=tone, note="24")
        put(9, y + 1, z, "air")
        if label == "DonutSMP":
            device = "iron_trapdoor"
        supported(9, y, 13 - z, device, facing="east" if delay else "south")
        for x in (2, 4):
            for h in (y, y + 1):
                put(x - 1, h, 12, "smooth_stone")
                put(x, h, 12, "oak_wall_sign", facing="east")
        supported(2, y, 11, "stone_pressure_plate")
        put(1, y, 11, "observer", facing="east")
        put(0, y - 1, 11, "packed_ice")
        put(0, y, 11, "note_block", instrument="chime", note="18")
        put(0, y + 1, 11, "air")
    for x, base in [(2, "soul_sand"), (4, "magma_block")]:
        put(x, 0, 13, base)
        for h in range(1, 16):
            for dx, dz in [(-1, 0), (1, 0), (0, 1), (0, -1)]:
                p = x + dx, h, 13 + dz
                if dz != -1 or h % 3 == 0:
                    put(*p, "glass" if dz == 1 else "smooth_stone")
            put(x, h, 13, "water", level="0")
        put(x, 16, 13, "glass")
    save(
        "ultrascale",
        "UltraScale_Annoyer_V1.0_" + label,
        f"Five independently parked clocks, master stop and twin lifts. Output repeater delay {delay} redstone ticks.",
    )


def sync():
    home = Path.home()
    folder = (
        Path(os.environ["APPDATA"]) / ".minecraft"
        if sys.platform == "win32"
        else (
            home / "Library/Application Support/minecraft"
            if sys.platform == "darwin"
            else home / ".minecraft"
        )
    ) / "schematics"
    print(folder, folder.is_dir())
    if folder.is_dir():
        for item in index:
            shutil.copy2(ROOT / item["file"], folder)


if __name__ == "__main__":
    for title in singles + pairs:
        modular(title)
    for label, d in [("DonutSMP", 2), ("Singleplayer", 0), ("Other_Universal", 3)]:
        tower(label, d)
    (ROOT / "schematic_index_manifest.json").write_text(
        json.dumps(index, indent=2) + "\n"
    )
    if "--sync" in sys.argv:
        sync()
