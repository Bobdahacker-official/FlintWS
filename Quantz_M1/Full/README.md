# Quantz M1 Rev F · Complete assembly

![Quantz M1 installed in the graphite housing](assembled.png)

[Interactive 3D model](Quantz-M1-Rev-F.glb) · [Mechanical assembly STEP](Quantz-M1-Rev-F.step) · [Case parts](../Case/README.md) · [Bare board](../README.md) · [Factory firmware](../firmware/README.md)

## Inside the enclosure

![Lid, populated Rev F board and mounting tray](exploded.png)

The 3D model includes the radio, connector openings, port legends and screw heads. The STEP assembly contains the PCB, lid and tray at their installed locations. Selected board components use simplified package geometry. The external antenna, cables and both cells are fitted during assembly.

## Recreate the assembly

Using the KiCad 9 STEP library, CadQuery 2.7.0 and Blender 4.3, run these commands from Quantz_M1. Set KICAD9_3DMODEL_DIR to the KiCad STEP library root.

```sh
python Case/enclosure.py
python Full/export_board.py
python Full/assemble.py
blender -b -t 2 -P Full/render.py
```

The exporter reconstructs the local VRML box models as solids and supplies them to KiCad along with the standard STEP library. The assembly script shifts the KiCad model down 1.6 mm to register its component face, then checks the solid intersections of each shell against the board and components. [Populated board STEP](board.step) · [Board GLB](board.glb)
