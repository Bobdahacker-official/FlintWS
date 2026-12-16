# Quantz M1 Rev E · Enclosure

![Graphite enclosure lid with the Quantz gem and matching tray](case.png)

[Board](../README.md) · [Installed assembly](../Full/README.md) · [3D case](case.glb) · [CAD assembly](case.step) · [Hardware list](../docs/assembly_extras.csv)

The enclosure measures 106 × 103 × 27.5 mm. Its two printed shells clamp the board at six grounded mounting holes. The lid lifts straight up. The recessed gem and wordmark take a contrasting paint fill or a second filament.

| Part | Print | Edit |
|---|---|---|
| Cover | [Lid STL](lid.stl) | [Lid STEP](lid.step) |
| Base | [Tray STL](tray.stl) | [Tray STEP](tray.step) |
| Optional contrasting logo | [Logo fill STL](logo-fill.stl) | [Parametric source](enclosure.py) |

Print in millimetres. Use an insulating material such as PETG, 0.2 mm layers and four perimeters. Lay the tray floor down and the lid exterior face down. For dual colour import the lid and fill as aligned parts of the same object before turning them together. The channel depth is 0.55 mm. Small port legends in the render are a print finish. The gem, QUANTZ and M1 are part of the solid model.

Use six M2 × 25 mm screws with head diameter up to 4 mm and head height up to 2 mm, plus six M2 hex nuts. Seat the nuts in the underside pockets, place the Rev E PCB component-side up, route the battery cable through the left channel and the antenna lead through the smaller opening beside the radio. Place the antenna outside the shell. Fit the lid and tighten the six screws evenly.

The two USB-C ports and Ethernet face the upper edge. USB3, antenna and battery access are on the left. The lower edge exposes microSD and the three field connectors. The top has screwdriver openings, GPIO slots, both test strips, recessed button access for a nonconductive probe, status windows, USB selectors, bus termination, SWD, the J10 link and XIAO service access. Lift the cover for soldering. The battery is external.

Run `python Case/enclosure.py` from the project with CadQuery 2.7.0. The geometry uses the PCB top surface as Z=0 and reads the hole and switch locations from parts.json.
