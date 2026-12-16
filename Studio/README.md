# Quantz M1 · 3D Studio

![Rev F in a graphite enclosure with jade lettering, rendered in Blender](full-photo.webp)

**[Download Quantz-M1-Studio.html](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-m1-rev-f/Studio/Quantz-M1-Studio.html?download=1)** · [GitHub file page](Quantz-M1-Studio.html) · [Optional ZIP](Quantz-M1-Studio.zip) · [Full](#full) · [Case](#case) · [Bare](#bare) · [PCB project](../Quantz_M1/)

Save **Quantz-M1-Studio.html** and open it in a current browser. If GitHub displays source, use the download icon on the file page. The single file includes the model, textures, viewer code and four studio renders plus 18 orthographic views. It works offline. Browsers without WebGL 2 can display the embedded gallery.

On a phone or tablet, drag with one finger to rotate, pinch to zoom and slide two fingers to pan. Choose **Studio render** for a close look at the selected model. The image button opens the gallery. Tap an image to enlarge it. Use **Return to 3D** to resume the same camera angle.

Choose **Full**, **Case** or **Bare**. Drag to orbit, scroll or pinch to zoom and use Shift + drag to pan. The arrows turn the view. Double-click or press Escape to return to the default angle. The toolbar has automatic rotation, light and dark backdrops and PNG export.

- **Dimensions** shows the assembled size in millimetres. Switch to a straight-on view to see the two axes aligned to that face.
- **Exploded view** separates the lid and tray. In Full mode the board lifts out with them. Layer spacing in this view is illustrative.
- The six views below use the same order in each sheet. The top and underside are in row one, the field connectors and USB/Ethernet edge in row two, and the radio side and opposite side in row three.

| Rev F geometry | Width × depth × height |
|---|---|
| Closed enclosure | 106 × 103 × 27.5 mm |
| Populated board including modeled protrusions | 99.97 × 97.75 × 17.02 mm |
| PCB laminate | 99 × 96 × 1.6 mm |

The enclosure dimensions come from the shell solids. The populated dimensions include modeled pins below the board and connectors beyond the outline. The interactive scene and the Cycles renders share the Rev F assembly and a separate [detail model](details.glb). It adds connector interiors, contact fingers, fasteners, solder and component markings. The graphite grain, paint, wire routing and fine component details are illustrative. External batteries, antennas and cables are omitted. The PCB and printing files are unchanged.

## Full

[Assembly CAD and exploded render](../Quantz_M1/Full/)

![Close-up of Ethernet and USB-C ports](ports-photo.webp)

![Assembled Rev F from six directions](full-six.webp)

## Case

[Lid, tray and logo print files](../Quantz_M1/Case/)

![Lid lifted above the tray](case-photo.webp)

![Empty housing from six directions](case-six.webp)

## Bare

[Board gallery and connector details](../Quantz_M1/gallery/)

![Populated PCB without the case](bare-photo.webp)

![Uncased populated Rev F from six directions](bare-six.webp)

## Rebuild the viewer

Run the commands below from the Studio directory with Node 22 or newer, Python 3 and Pillow. The bundler reads the Rev F GLB and both KiCad artwork maps directly from the sibling Quantz_M1 directory.

```sh
npm ci
python3 texture.py
node dimensions.mjs
node build.mjs
python3 package.py
```

The detailed model and seven WebP images are included. The viewer uses Three.js with soft shadows, surface textures and the same lighting environment used for the oblique renders. The included studio.exr is a CC0 environment map by Greg Zaal of [Poly Haven](https://polyhaven.com), distributed with Blender. Set M1_EXR to use a different map during both build and packaging.

### Regenerate the model and images

Use Blender 4.3 with Cycles and a Python environment with NumPy, Pillow and pyoidn. Run these commands before building the HTML. The dimensions script checks the new model against the original assembly and board extents to within 0.01 mm.

```sh
blender -b -t 2 --python-exit-code 1 -P detail.py
for part in full case bare; do
  PORTRAIT="$part" PX=1560 SAMPLES=18 blender -b -t 2 --python-exit-code 1 -P photograph.py
  SHEET="$part" SAMPLES=7 blender -b -t 2 --python-exit-code 1 -P photograph.py
done
PORTRAIT=ports PX=1560 SAMPLES=13 blender -b -t 2 --python-exit-code 1 -P photograph.py
python3 finish.py *-photo.png *-six.png
```

### Test the packaged viewer

With Playwright for Python and Chromium installed, run `python3 test_viewer.py`. Set CHROMIUM to your browser executable if necessary. This compares the HTML with its ZIP copy, checks for external requests, exercises all three modes, measurements and image export, and opens the offline gallery with WebGL disabled.
