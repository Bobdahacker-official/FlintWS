"""Boot a disposable Fabric world and test the decoded schematics."""

from verify_schematics import decode, root
import time, subprocess

folder = root / ".test-server"


def send(s):
    print(s, file=console)


def read_console():
    line = log.readline()
    if not line and server.poll() is not None:
        raise RuntimeError(
            f"Fabric exited with status {server.returncode}. See {output}"
        )
    return line


def wait(token):
    end = time.monotonic() + 120
    while time.monotonic() < end:
        line = read_console()
        if not line:
            time.sleep(0.02)
            continue
        if token in line:
            return
    raise TimeoutError(token)


def sprint(n):
    send(f"tick sprint {n}")
    wait("Sprint completed")


def inspect(commands):
    send("\n".join(commands))
    send("say ENDTEST")
    rows = []
    end = time.monotonic() + 10
    while time.monotonic() < end:
        line = read_console()
        if "ENDTEST" in line:
            return rows
        if "SIGNAL" in line:
            rows.append(line.strip().split("SIGNAL ")[1])
        if not line:
            time.sleep(0.01)
    raise TimeoutError


ys = range(65, 78, 3)


def parked(expected):
    actual = inspect(
        [f"execute if block 10 {y} 6 observer run say SIGNAL {y}" for y in ys]
    )
    assert actual == list(map(str, expected)), (actual, expected)


def exercise():
    offset = log.tell()
    send("tick freeze")
    send("forceload add 0 0")
    send("forceload add -16 -16 31 31")
    time.sleep(4)
    sprint(80)
    for path in sorted(root.glob("schematics/ultrascale/*")):
        print(path.name, flush=True)
        send("fill 0 64 0 15 80 15 air strict")
        sprint(30)
        for (x, y, z), state in decode(path).items():
            if state != "air":
                send(f"setblock {x} {64+y} {z} {state} strict")
        # Trigger fluid updates after strict placement suppresses them.
        for x, base in [(2, "soul_sand"), (4, "magma_block")]:
            send(f"setblock {x} 64 13 dirt")
            if "Universal" in path.name:
                send(f"fill {x} 65 13 {x} 78 13 kelp_plant strict")
                send(f"setblock {x} 79 13 kelp strict")
                send(f"setblock {x} 65 13 water")
                sprint(30)
            send(f"setblock {x} 64 13 {base}")
        sprint(300)
        assert (
            len(
                inspect(
                    [
                        f"execute if block {x} 79 13 bubble_column[drag={drag}] run say SIGNAL {x}"
                        for x, drag in [(2, "false"), (4, "true")]
                    ]
                )
            )
            == 2
        )
        parked(ys)
        send("setblock 2 65 11 stone_pressure_plate[powered=true]")
        sprint(2)
        assert inspect(
            ["execute if block 0 65 11 note_block[powered=true] run say SIGNAL chime"]
        ) == ["chime"]
        send("setblock 2 65 11 stone_pressure_plate")
        sprint(12)
        for y, x in zip(ys, [7, 5, 4, 3, 2]):
            power = "true" if ((y - 64) // 2) % 2 else "false"
            send(f"setblock {x} 65 7 air")
            send(f"setblock {x} 65 7 lever[face=wall,facing=south,powered={power}]")
            send(f"setblock {x} 66 7 stone")
            send(f"setblock {x} 66 7 air")
            sprint(40)
            parked([v for v in ys if v > y])
        sprint(600)
        single = "Single" in path.name

        def signals():
            result = []
            for i, y in enumerate(ys):
                device = (
                    "iron_trapdoor"
                    if "Donut" in path.name
                    else [
                        "bell",
                        "iron_trapdoor",
                        "waxed_copper_trapdoor",
                        "piston",
                        "bell",
                    ][i]
                )
                for z, b in [
                    (7, "observer"),
                    (5 if single else 9, "note_block"),
                    (8 if single else 4, device),
                ]:
                    prop = "extended" if b == "piston" else "powered"
                    result.append(
                        f"execute if block 9 {y} {z} {b}[{prop}=true] run say SIGNAL {y}-{z}"
                    )
            return inspect(result)

        samples = []
        for _ in range(18):
            samples.append(signals())
            send("tick step 1")
            time.sleep(0.11)
        print(
            {k: sum(k in s for s in samples) for k in sorted(set().union(*samples))},
            flush=True,
        )
        assert len(set().union(*samples)) == 15 and not set.intersection(
            *map(set, samples)
        )
        send("setblock 0 65 7 air")
        send("setblock 0 65 7 lever[face=wall,facing=south,powered=true]")
        send("setblock 0 66 5 stone")
        send("setblock 0 66 5 air")
        sprint(60)
        parked(ys)
        assert not signals()
        send("setblock 0 65 7 air")
        sprint(60)
        parked([])

    send("fill 0 64 0 15 80 15 air strict")
    send("forceload remove -16 -16 31 31")
    send("tick unfreeze")
    return offset


if __name__ == "__main__":
    if not (folder / "server.jar").is_file():
        raise SystemExit("Run python scripts/setup_server.py first.")
    eula = folder / "eula.txt"
    if not eula.exists() or "eula=true" not in eula.read_text().splitlines():
        raise SystemExit(
            f"Review https://aka.ms/MinecraftEULA and record acceptance in {eula}"
        )
    java = folder / "jre/bin/java"
    output = folder / "headless.log"
    with output.open("w") as writer, output.open() as log:
        server = subprocess.Popen(
            [
                str(java) if java.exists() else "java",
                "-Xmx1500M",
                "-cp",
                "libs/*",
                "net.fabricmc.loader.impl.launch.server.FabricServerLauncher",
                "nogui",
            ],
            cwd=folder,
            stdin=subprocess.PIPE,
            stdout=writer,
            stderr=subprocess.STDOUT,
            text=True,
            bufsize=1,
        )
        console = server.stdin
        try:
            wait("Done (")
            time.sleep(2)
            offset = exercise()
        finally:
            if server.poll() is None:
                send("stop")
                server.wait(timeout=60)
        assert server.returncode == 0
        log.seek(offset)
        errors = [
            line
            for line in log
            if any(
                word in line.lower()
                for word in (
                    "/error",
                    "burnout",
                    "unexpected error",
                    "<--[here]",
                    "not loaded",
                    "unknown block",
                )
            )
        ]
        assert not errors, errors[:5]
        print(
            "Live scenarios passed. Startup diagnostics:",
            [
                line.strip()
                for line in output.read_text().splitlines()
                if "/ERROR" in line
            ],
        )
