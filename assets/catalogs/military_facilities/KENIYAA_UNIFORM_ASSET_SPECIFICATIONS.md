# Republic of KENIYAA — Uniform Asset Specifications

These are approved visual design references supplied by the project owner. They define the appearance of future 3D character assets. This document is an asset-production/import specification only: it does not implement wanted-level spawning, AI, police or army gameplay.

## 1. Republic Army combat uniform

**Reference:** user-supplied Army Combat Uniform concept sheet.

- Main palette: olive / black tactical camouflage, intended to read against savanna and urban environments.
- Head kit: combat helmet, balaclava, headset and helmet emblem.
- Upper body: dark plate carrier with modular pouch layout, radio and chest identification.
- Identification: KENIYAA chest tab; Republic Army/unit emblem; KENIYAA flag patch on right arm; gold wings, crossed spears and star unit insignia on left arm; K-7 patch.
- Lower body: matching camouflage trousers, utility belt, knee pads, gloves and combat boots.
- Target asset variants: full combat kit; helmet/headgear variant; equipment/vest detail variant.
- Visual target: olive and black materials, readable insignia at Android gameplay distance, restrained texture complexity.

## 2. Republic of KENIYAA Police tactical uniform

**Reference:** user-supplied Police Tactical Uniform concept sheet.

- Main palette: dark navy blue and black.
- Head kit: dark cap with clear KENIYAA POLICE lettering and crest.
- Upper body: navy tactical shirt and black vest with prominent KENIYAA POLICE chest identification, body camera, radio and modular pouches.
- Identification: KENIYAA flag patch on right arm; shield/star/spears/laurel police badge on left shoulder; chest badge and cap emblem.
- Lower body: navy tactical trousers, utility belt, knee pads, gloves and black boots.
- Visual target: clear navy/black separation and legible police markings at Android gameplay distance.

## 3. Required deliverable format

The concept sheets are 2D visual references, not rigged 3D character assets. A finished asset must be delivered as a Godot-compatible GLB/glTF character with:
- complete, clean humanoid mesh and UVs;
- separate PBR material/texture sets for uniform, gear, insignia and skin;
- humanoid armature with named bones suitable for retargeting;
- neutral bind/rest pose and tested skin weights;
- separate equipment meshes where practical (helmet, vest, radio, belt, gloves, boots and patches);
- LOD variants suitable for Android, with texture resolutions and material count controlled;
- source attribution and license record;
- matching Godot .glb.import sidecar after import.

## 4. Asset separation and scope

Keep Army and Police as separate character asset families. Do not merge police uniform pieces into the Army model. Do not implement wanted-level spawning, NPC behaviour, placement or game logic as part of this asset task.

## 5. Completion criteria

Do not mark either uniform complete based only on these concept images or generic soldier/police models. Completion requires the actual 3D model files, rig, textures, insignia, import sidecars, license/attribution record and successful Godot import verification.