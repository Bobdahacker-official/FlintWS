import json, math, nbtlib
from pathlib import Path
from litemapy import Schematic

root = Path(__file__).resolve().parents[1]
registry = json.loads((root / "scripts/blocks.json").read_text())


def decode(path):
    n = nbtlib.load(path, gzipped=True)
    assert (
        n["Version"] == 6 and n["SubVersion"] == 1 and n["MinecraftDataVersion"] == 4903
    )
    r = n["Regions"]["Build"]
    dims = tuple(int(r["Size"][k]) for k in "xyz")
    w, h, d = dims
    assert r["Size"] == n["Metadata"]["EnclosingSize"]
    pal = []
    for entry in r["BlockStatePalette"]:
        name = str(entry["Name"]).removeprefix("minecraft:")
        props = dict(entry.get("Properties", {}))
        valid, defaults = registry[name]
        assert props.keys() == defaults.keys() and all(
            v in valid[k] for k, v in props.items()
        )
        pal.append(
            name
            + (
                "[" + ",".join(f"{k}={v}" for k, v in props.items()) + "]"
                if props
                else ""
            )
        )
    assert pal[0] == "air" and n["Metadata"]["Name"] == path.stem
    bits = max(2, (len(pal) - 1).bit_length())
    words = r["BlockStates"]
    assert isinstance(words, nbtlib.LongArray) and len(words) == math.ceil(
        w * h * d * bits / 64
    )
    data = int.from_bytes(
        b"".join(int(i).to_bytes(8, "little", signed=True) for i in words), "little"
    )
    states = {}
    native = Schematic.load(str(path)).regions["Build"]
    for i in range(w * h * d):
        p = i % w, i // (w * d), i // w % d
        idx = (data >> (i * bits)) & ((1 << bits) - 1)
        assert idx < len(pal)
        states[p] = pal[idx]
        assert native[p].id == "minecraft:" + pal[idx].split("[")[0]
        assert dict(native[p].properties()) == dict(
            r["BlockStatePalette"][idx].get("Properties", {})
        )
    for (x, y, z), s in states.items():
        if s.startswith("note_block"):
            assert states[x, y + 1, z] == "air"
        if s.startswith("water"):
            assert s == "water[level=0]"
            for dx, dy, dz in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]:
                for a in (-1, 1):
                    assert not states.get(
                        (x + a * dx, y + a * dy, z + a * dz), ""
                    ).startswith(("repeater", "redstone_wire"))
    if path.parent.name == "ultrascale":
        assert w == d == 16
        for y in range(1, 14, 3):
            for x, block, prop in [
                (8, "sticky_piston", "extended=true"),
                (9, "piston_head", "type=sticky"),
                (10, "observer", "facing=south"),
            ]:
                s = states[x, y, 6]
                assert (
                    s.startswith(block)
                    and prop in s
                    and (x == 10 or "facing=east" in s)
                )
            assert (
                "facing=north" in states[9, y, 7]
                and "lever" in states[[7, 5, 4, 3, 2][(y - 1) // 3], 1, 7]
            )
    else:
        pair = [p for p, s in states.items() if s.startswith("observer")]
        a, b = sorted(pair)
        assert (
            b[2] == a[2] + 1
            and "facing=south" in states[a]
            and "facing=north" in states[b]
        )
    assert sum(v != "air" for v in states.values()) == n["Metadata"]["TotalBlocks"]
    return states


if __name__ == "__main__":
    manifest = json.loads((root / "schematic_index_manifest.json").read_text())
    assert len(manifest) == 23 and {root / i["file"] for i in manifest} == set(
        root.glob("schematics/*/*.litematic")
    )
    for item in manifest:
        states = decode(root / item["file"])
        assert [max(a) + 1 for a in zip(*states)] == item["dimensions"]
        assert sum(v != "air" for v in states.values()) == item["blocks"]
    print("23 files passed")
