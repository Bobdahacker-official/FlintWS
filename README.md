# FlintWS
Great server one 2 three use Better than NGINX 

## Java 26.2 schematics

See [installation, switches and upload checklist](UPLOAD_GUIDE.md) and the [file manifest](schematic_index_manifest.json).

### Build and check

Run from the repository root with Python 3.12. The optional server test uses curl and Java 25 on PATH or in `.test-server/jre/`. It replaces blocks in the dedicated test world at X/Z 0–15 and Y 64–80. Keep this world disposable.

```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
python scripts/build_schematics.py
python tests/verify_schematics.py
python scripts/setup_server.py
```

After accepting the [Minecraft EULA](https://aka.ms/MinecraftEULA) in `.test-server/eula.txt` with `eula=true`, run `python tests/headless.py`. The runner starts the loopback server, exercises strict block placement and neighbor updates, then stops it. See `.test-server/headless.log` for the console transcript. Use `python scripts/build_schematics.py --sync` to refresh an existing default local schematics folder.

### Format and sources

- [Mojang release metadata](https://piston-meta.mojang.com/v1/packages/0bbb47da5ac1ca531f54c4c0152f80571068fab2/26.2.json) identifies the server JAR by SHA-1. Its embedded version.json reports world_version 4903 and Java 25.
- [26.2 block report](https://raw.githubusercontent.com/misode/mcmeta/26.2-summary/blocks/data.json) supplies the subset of allowed values and complete defaults in scripts/blocks.json. Values in the palette are strings.
- [Litematica 0.28.10 for 26.2](https://modrinth.com/mod/litematica/version/QI9vZmCq) declares version 7.1 and accepts major versions 1 through 7 in its metadata reader. These files use Litemapy's 6.1 layout, a gzip stream containing big-endian NBT with MinecraftDataVersion, Version, SubVersion, Metadata and one named region. Air occupies palette slot zero. For each XYZ position, the index is x + width × (z + depth × y). Pack indices continuously from the low bit of each long, crossing word boundaries, with max(2, ceil(log2(palette size))) bits. The independent decoder checks every index against Litemapy.
- [Fabric server profile](https://meta.fabricmc.net/v2/versions/loader/26.2/0.20.1/server/json) supplies the loader classpath. The scenario uses Fabric API 0.161.2+26.2. It samples block states after 600 ticks, including both sides of each clock. The tests exercise Fabric mechanics, not server plugins or audible playback.
