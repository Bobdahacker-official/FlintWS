# UltraScale Annoyer · Java Edition 26.2

[20 modular loops](schematics/modular/) · [3 five-layer towers](schematics/ultrascale/) · [Placement and sharing guide](UPLOAD_GUIDE.md) · [Test results](TEST_RESULTS.md)

Start with a pair of observers and a bell, or run five sound decks from one control panel. Each tower fits in a **16 × 17 × 16** space and ships with all five clocks stopped. Dimensions throughout are **X × Y × Z**.

![Singleplayer tower from the wiring side, showing five stacked decks and the rising master line](docs/screenshots/tower.png)

*Singleplayer from the wiring side. All nine screenshots were captured in Minecraft Java 26.2 with the HUD hidden.*

## Choose a tower

| Download | Non-air blocks | Output timing | Second output |
|---|---:|---|---|
| [Singleplayer](schematics/ultrascale/UltraScale_Annoyer_V1.0_Singleplayer.litematic) | 956 | Direct observer pulses | Bells, trapdoors and a piston |
| [DonutSMP](schematics/ultrascale/UltraScale_Annoyer_V1.0_DonutSMP.litematic) | 970 | 2 redstone ticks | Iron trapdoors |
| [Universal](schematics/ultrascale/UltraScale_Annoyer_V1.0_Other_Universal.litematic) | 970 | 3 redstone ticks | Bells, trapdoors and a piston |

Each floor also drives a note block tuned to 24. The repeaters delay the outputs while the observer pair runs at its original speed.

![Singleplayer tower from the lift side with all five sea lantern walkways visible](docs/screenshots/front.png)

## Load your first build

1. Install Litematica and MaLiLib for Java 26.2. Open a file link above and use **Download raw file** on GitHub. For the whole pack, use **Code → Download ZIP** on this branch and extract the two folders inside `schematics/`.
2. Copy the file or folders into your Minecraft instance's `schematics/` directory. Open Litematica's **Load Schematics** menu and create a placement.
3. For a tower, align the unrotated origin to multiples of 16 on X and Z. Clear the volume, include air, and preserve block states when pasting. Keep the space above every note block empty.
4. Stand at local **(4, 1, 9)** and face north. Flip the rightmost lever to start the bottom deck. Flip it back to stop, or power the far-left master lever to silence all five.

## Read the control panel

![Six parked switches as seen from the ground floor, with the master at the far left](docs/screenshots/controls.png)

*Ground-floor cutaway, looking north. The upper decks have been removed for visibility.*

The master overrides the five individual switches. Releasing it restarts any decks you left enabled. To park the whole tower before copying it, restore these positions first.

| Local X, left to right | Switch | Powered when parked |
|---:|---|---|
| 0 | Master stop | No |
| 2 | Floor 5 · Bone | Yes |
| 3 | Floor 4 · Clay | No |
| 4 | Floor 3 · Amethyst | No |
| 5 | Floor 2 · Emerald | Yes |
| 7 | Floor 1 · Gold | Yes |

Torch columns invert some signals, so the parked handles point in different directions. Each extended sticky piston holds one observer out of line. Retracting it brings the two observer faces together.

| Universal · Parked clock | DonutSMP · Master line |
|---|---|
| ![Offset observers, sticky piston, repeaters and note block on bone](docs/screenshots/clock.png) | ![Rear view of the five branches off the rising master line](docs/screenshots/wiring.png) |

## Ride the lifts

| Ground floor · Entrance cutaway | Exterior · Glass shafts |
|---|---|
| ![The two entrances and the chime pressure plate](docs/screenshots/lifts.png) | ![Twin bubble columns viewed through glass](docs/screenshots/shaft.png) |

Face south from the controls. **Right goes up** over soul sand at X=2. **Left goes down** over magma at X=4. The pressure plate at the up entrance triggers a chime. If the water stays still after a strict paste, replace the two base blocks to trigger fluid updates. See the [lift and kelp instructions](UPLOAD_GUIDE.md#placement-and-operation) for rebuilding a column.

## Try a smaller loop

| [Bell + Note Block](schematics/modular/Annoying%20Bell%20%2B%20Note%20Block%20Loop%20%285%20Blocks%29%20with%20Observers.litematic) | [Gold Glockenspiel](schematics/modular/Annoying%20Gold%20Glockenspiel%20Loop%20%285%20Blocks%29%20with%20Observers.litematic) |
|---|---|
| ![Bell and note block on opposite ends of a facing observer pair](docs/screenshots/bell.png) | ![Two observers beside a note block supported by gold](docs/screenshots/gold.png) |

Place bells on solid support and leave pistons room to extend. If a strict paste leaves the loop idle, replace one observer facing its partner. Remove either observer to stop it. Module titles count the required air cell above a note block. The [manifest](schematic_index_manifest.json) lists non-air counts and bounding boxes separately.

### How the screenshots were taken

The capture world used the official Java 26.2 demo client on a 1600 × 900 virtual display. A local data pack placed the decoded block states with `setblock strict` and moved the spectator camera between views. The two modules stand on display platforms that are separate from the schematic files.

## Rebuild and test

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

When HTTPS_PROXY is set, the headless runner uses a temporary loopback relay for Mojang’s public keys. It fetches the keys over HTTPS and passes the response through unchanged. The runner checks the full server log from startup through shutdown. Run `python tests/test_mojang_keys.py` to check both connection modes.

## Format and sources

- [Mojang release metadata](https://piston-meta.mojang.com/v1/packages/0bbb47da5ac1ca531f54c4c0152f80571068fab2/26.2.json) identifies the server JAR by SHA-1. Its embedded version.json reports world_version 4903 and Java 25.
- [26.2 block report](https://raw.githubusercontent.com/misode/mcmeta/26.2-summary/blocks/data.json) supplies the subset of allowed values and complete defaults in scripts/blocks.json. Values in the palette are strings.
- [Litematica 0.28.10 for 26.2](https://modrinth.com/mod/litematica/version/QI9vZmCq) declares version 7.1 and accepts major versions 1 through 7 in its metadata reader. These files use Litemapy's 6.1 layout, a gzip stream containing big-endian NBT with MinecraftDataVersion, Version, SubVersion, Metadata and one named region. Air occupies palette slot zero. For each XYZ position, the index is x + width × (z + depth × y). Pack indices continuously from the low bit of each long, crossing word boundaries, with max(2, ceil(log2(palette size))) bits. The independent decoder checks every index against Litemapy.
- [Fabric server profile](https://meta.fabricmc.net/v2/versions/loader/26.2/0.20.1/server/json) supplies the loader classpath. The scenario uses Fabric API 0.161.2+26.2. It samples block states after 600 ticks, including both sides of each clock.
