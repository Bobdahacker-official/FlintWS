"""Install pinned, loopback-only test server. Requires Java 25 and curl."""

import hashlib, json, subprocess
from pathlib import Path

folder = Path(__file__).resolve().parents[1] / ".test-server"
folder.mkdir(exist_ok=True)


def get(dest, url, digest):
    path = folder / dest
    path.parent.mkdir(exist_ok=True)
    if not path.exists() or hashlib.sha1(path.read_bytes()).hexdigest() != digest:
        subprocess.run(["curl", "-fsSL", "--retry", "3", url, "-o", path], check=True)
    if hashlib.sha1(path.read_bytes()).hexdigest() != digest:
        raise ValueError(dest)


sha = "823e2250d24b3ddac457a60c92a6a941943fcd6a"
get("server.jar", f"https://piston-data.mojang.com/v1/objects/{sha}/server.jar", sha)
api = "0.161.2+26.2"
get(
    "mods/api.jar",
    f"https://maven.fabricmc.net/net/fabricmc/fabric-api/fabric-api/{api}/fabric-api-{api}.jar",
    "8f9e9b7263127296ff1c607b3944138599ce9919",
)
profile = json.loads(
    subprocess.check_output(
        [
            "curl",
            "-fsSL",
            "https://meta.fabricmc.net/v2/versions/loader/26.2/0.20.1/server/json",
        ]
    )
)
for lib in profile["libraries"]:
    group, name, v = lib["name"].split(":")
    url = f"{lib['url']}{group.replace('.','/')}/{name}/{v}/{name}-{v}.jar"
    get(
        f"libs/{name}.jar",
        url,
        lib.get("sha1") or "7c7f9831e9f27b303d5d08decb5f4258a9f03296",
    )
(folder / "server.properties").write_text("""server-ip=127.0.0.1
level-name=schematic-tests
level-type=minecraft:flat
generator-settings={"layers":[{"block":"minecraft:bedrock","height":1}],"biome":"minecraft:plains"}
view-distance=3
simulation-distance=3
pause-when-empty-seconds=-1
""")
