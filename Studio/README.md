# Quantz M1 · 3D Studio

![Rev F at one scale, assembled on the left, empty case in the centre, and populated board on the right](lineup.png)

**[Download Quantz-M1-Studio.html](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-m1-rev-f/Studio/Quantz-M1-Studio.html?download=1)** · [GitHub file page](Quantz-M1-Studio.html) · [Optional ZIP](Quantz-M1-Studio.zip) · [Full](#full) · [Case](#case) · [Bare](#bare) · [PCB project](../Quantz_M1/)

Save **Quantz-M1-Studio.html** and open it in a current browser. If GitHub displays source, use the download icon on the file page. The single file includes the model, textures, viewer code and all 18 rendered angles. It works offline. Browsers without WebGL 2 can display the embedded gallery.

On a phone or tablet, drag with one finger to rotate, pinch to zoom and slide two fingers to pan. The image button opens the gallery. Tap a sheet to enlarge it. Use **Return to 3D** to resume the same camera angle.

Choose **Full**, **Case** or **Bare**. Drag to orbit, scroll or pinch to zoom and use Shift + drag to pan. The arrows turn the view. Double-click or press Escape to return to the default angle. The toolbar has automatic rotation, light and dark backdrops and PNG export.

- **Dimensions** shows the assembled size in millimetres. Switch to a straight-on view to see the two axes aligned to that face.
- **Exploded view** separates the lid and tray. In Full mode the board lifts out with them. Layer spacing in this view is illustrative.
- The six views below use the same order in each sheet. The top and underside are in row one, the field connectors and USB/Ethernet edge in row two, and the radio side and opposite side in row three.

| Rev F geometry | Width × depth × height |
|---|---|
| Closed enclosure | 106 × 103 × 27.5 mm |
| Populated board including modeled protrusions | 99.97 × 97.75 × 17.02 mm |
| PCB laminate | 99 × 96 × 1.6 mm |

The enclosure dimensions come from the shell solids. The populated dimensions include modeled pins below the board and connectors beyond the outline. Several component packages use simplified geometry. The renders show a graphite finish with jade paint fill and printed legends. External cells, antenna, loose wiring and cables are omitted.

## Full

[Assembly CAD and exploded render](../Quantz_M1/Full/)

![Assembled Rev F from six directions](full-six.png)

## Case

[Lid, tray and logo print files](../Quantz_M1/Case/)

![Empty housing from six directions](case-six.png)

## Bare

[Board gallery and connector details](../Quantz_M1/gallery/)

![Uncased populated Rev F from six directions](bare-six.png)

## Rebuild the viewer

Run the commands below from the Studio directory with Node 22 or newer, Python 3 and Pillow. The bundler reads the Rev F GLB and both KiCad artwork maps directly from the sibling Quantz_M1 directory.

```sh
npm ci
python3 texture.py
node dimensions.mjs
node build.mjs
python3 package.py
```

Use Blender 4.3 with Cycles for the stills. The six-view sheets use a parallel projection. The viewer uses [Three.js environment lighting](https://threejs.org/docs/pages/RoomEnvironment.html), soft directional shadows, a contact shadow and the same [glTF model](../Quantz_M1/Full/Quantz-M1-Rev-F.glb). The [Blender glTF documentation](https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html) describes its material channels.

```sh
PX=2700 SAMPLES=48 blender -b -t 2 --python-exit-code 1 -P photograph.py
for part in full case bare; do
  SHEET="$part" SAMPLES=20 blender -b -t 2 --python-exit-code 1 -P photograph.py
done
```

To test the standalone HTML and its matching ZIP with Playwright for Python, install Chromium through Playwright or set the CHROMIUM environment variable to its executable. Run `python3 test_viewer.py`. This checks that only the HTML is requested, exercises the seven view controls at phone size, inspects the exported PNG signature and checks the gallery with WebGL disabled.
