# C1 Studio

[Download the offline HTML](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Studio/Quantz-C1-Studio.html?download=1) · [ZIP](Quantz-C1-Studio.zip) · [GLB](C1-detail.glb) · [KiCad files](../Hardware/)

Open the downloaded HTML in a WebGL 2 browser. Choose the bare carrier, enclosure or full assembly. Drag to rotate and pinch or scroll to zoom. Use the camera presets to inspect the ports and underside.

To rebuild from this directory, run `npm ci`, `node build.mjs` and `python3 package.py`. The [render script](render.sh) generates the studio views using Blender. The lighting environment is Blender's CC0 studio light.
