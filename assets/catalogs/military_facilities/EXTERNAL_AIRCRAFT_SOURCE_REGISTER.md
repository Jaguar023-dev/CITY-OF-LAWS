# External aircraft source register — KENIYAA military

These are ready-made external sources identified for the fictional Republic of KENIYAA. They are source candidates, not yet imported repository assets. Do not reference them from a Godot scene until their GLB files are downloaded, checked into Git and imported by Godot.

## Modern fighter — Stealth Fighter
- [Source page](https://tevy.dev/models/stealth-fighter)
- [LOD0 GLB](https://tevy.dev/models/stealth-fighter/v1/lod0.glb) · [LOD1 GLB](https://tevy.dev/models/stealth-fighter/v1/lod1.glb) · [LOD2 GLB](https://tevy.dev/models/stealth-fighter/v1/lod2.glb)
- License: CC0 1.0.
- Published specs: LOD0 40,467 triangles / 1.7 MB; LOD1 13,269 triangles / 617 KB; LOD2 3,976 triangles / 224 KB.
- Listed moving parts: canopy, flaps, ailerons, rudder, stabilators and landing gear.
- Android recommendation: retain all three LODs; use LOD2 at distance and LOD1 at medium distance, subject to visual testing.

## Dedicated patrol aircraft — Maritime Patrol Plane
- [Source page and GLB download](https://mint.gg/free-3d-models/maritime-patrol-plane?download=glb)
- License: CC0 1.0.
- Published specs: 19,910 triangles, 1.7 MB, one mesh, one material and three embedded textures.
- Static mesh: no skeleton or animation clips. Intended as a fictional KENIYAA maritime/coastal patrol aircraft.

## Acquisition state
**Not yet imported.** The execution environment could not retrieve the external binary GLB payloads from their hosts, so no downloaded model files are represented as committed. Existing in-repository jet trainer and radial warbird remain trainer/historical candidates, not replacements for a modern fighter.

Acceptance steps: download the GLBs; verify file signatures and sizes; inspect mesh/material/texture/node counts; preserve license records; commit binaries; generate matching `.glb.import` sidecars through Godot 4; run headless import validation.
