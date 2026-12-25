# External aircraft source register — KENIYAA military and government aviation

The sources below were downloaded, normalized for Godot 4.3 where required, imported, and committed under `assets/external/aviation/`. Imported assets are not yet considered flight-physics or Android-rendering accepted until the aviation acceptance suite passes.

## Modern fighter — Tevy Stealth Fighter
- Source: https://tevy.dev/models/stealth-fighter
- Downloaded: LOD0 and LOD2 GLBs.
- Committed: `stealth-fighter-lod0.glb`, `stealth-fighter-lod2.glb`, matching import sidecars and embedded texture maps.
- Licence: CC0 1.0 Universal, as recorded by the source register.
- Published source hierarchy includes canopy, flaps, ailerons, rudder, stabilators and landing gear. The game searches for these moving-part nodes; exact imported node names and animation response remain subject to runtime acceptance.
- LOD1 was not downloaded. Current implementation uses LOD0 near and LOD2 at distance; the range transition still requires visual/device testing.

## Dedicated maritime patrol — Mint Maritime Patrol Plane
- Source: https://mint.gg/free-3d-models/maritime-patrol-plane
- Committed: `maritime-patrol-plane.glb`, matching import sidecar and three embedded texture maps.
- Licence: CC0 1.0 Universal.
- Published source: 19,910 triangles, one mesh, one material and three textures. It is a static mesh without a source rig or animation clips. The game adds four procedural propeller assemblies; no source-animated surfaces are claimed.

## Military transport — Mint Military Cargo Plane
- Source: https://mint.gg/free-3d-models/military-cargo-plane
- Committed: `military-cargo-plane.glb` and matching import sidecar.
- Licence: CC0 1.0 Universal.
- Static source mesh. The game adds four procedural propeller assemblies and a separate flight-physics profile; no source rig or moving parts are claimed.

## Military transport helicopter — Mint Military Transport Helicopter
- Source: https://mint.gg/free-3d-models/military-transport-helicopter
- Committed: `military-transport-helicopter.glb` and matching import sidecar.
- Licence: CC0 1.0 Universal.
- Static source mesh. The game adds procedural main/tail rotor visuals and physical skid collision; no source rotor rig or animation clips are claimed.

## Import and verification state
- The four source categories above are represented by five committed GLB files (fighter LOD0/LOD2 plus patrol, military cargo and military transport helicopter).
- Godot 4.3 generated matching import sidecars in an isolated import project. The main project CI and runtime asset-capability tests are still required before calling the imports fully accepted.
- Asset commit: `1a3ec04` (specialist models and import metadata).
- The source models are now secured in the repository; cockpit, flight, landing, collision, material appearance and Android performance remain separate acceptance items.
