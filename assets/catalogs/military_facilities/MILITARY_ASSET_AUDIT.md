# Military asset audit — repository inventory

Branch: `Repo`. Generated from the Git tree, not a Godot runtime session.

## Scope checked
- Military, police, aircraft and field-camp GLB assets: **181**.
- Related texture images: **79**.
- Missing GLB `.glb.import` sidecars in this scope: **0**.
- Missing texture `.import` sidecars in this scope: **0**.

This confirms tracked source files and sidecar presence only. It does not prove Godot imported each file successfully, that materials resolve, that texture dimensions are Android-appropriate, or that collisions are correct.

## Existing character bases
- Army: `assets/external/people/soldier.glb`; `assets/external/security/military/special-forces-soldier.glb`.
- Police: `assets/external/security/police/riot-police-officer.glb`; `assets/external/security/police/swat-police-officer.glb`.
- Soldier textures: camouflage, cargo and face maps.
- Police textures: SWAT and riot diffuse, normal and ORM maps.

**Exact KENIYAA uniform acceptance remains open.** The supplied flag patch, gold Army wings/crossed-spears emblem, K-7 tab, chest lettering, police chest panel, cap lettering and shoulder crest have not been verified as applied to the 3D assets.

## Rig and animation audit
No dedicated military animation/rig/skeleton folder or standalone `.anim` files were found in the repository tree search. Some GLBs may contain embedded skeletons or animation clips; that requires GLTF inspection and Godot retarget testing. Rigs and animation compatibility remain **unverified**.

## Vehicle variation inventory
Existing candidate families include:
- APCs: 8x8 APC, armoured personnel carrier, tracked APC and wheeled APC.
- Protected mobility: MRAP 4x4 and armoured car.
- Armour: light tank, main battle tank and battle tank.
- Support: army cargo truck, 6x6 cargo truck, supply truck, command vehicle, recovery vehicle and fuel tanker.
- Police/security: armoured security van, SWAT armoured truck, police SUV, police patrol car LOD0/LOD1 and police patrol helicopter.

This is a file inventory, not a quality audit. Remaining checks include duplicate silhouettes, LOD consistency, material/texture assignment, wheel/track articulation, collision proxies, license records and Godot import results.

## Repository-wide sidecar exceptions outside military scope
The broader `assets/external/` scan found four GLBs without matching import sidecars:
- `assets/external/national/flag-pole-generic-innerscene.glb`
- `assets/external/rural/animals/belted-galloway-cow.glb`
- `assets/external/rural/animals/farm-chicken.glb`
- `assets/external/rural/animals/nubian-goat.glb`

These are outside the military asset scope but should be addressed in the overall asset audit.

## Status summary
| Area | Status |
|---|---|
| Existing military/police/aircraft source files | Tracked in Git |
| Matching import sidecars in this scope | Present |
| Modern fighter source | Identified; binary not yet imported |
| Dedicated patrol aircraft source | Identified; binary not yet imported |
| Exact KENIYAA uniforms | Not verified / incomplete |
| Humanoid rigs and animation clips | Unverified |
| Vehicle variation file inventory | Catalogued; quality audit pending |
| Material/texture runtime validation | Pending Godot import inspection |
