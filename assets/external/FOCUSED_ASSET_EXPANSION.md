# Focused asset expansion — six approved collections

This expansion is intentionally restricted to the six asset categories requested by the project owner. No other asset category is in scope.

## 1. Military facilities and operational interiors
The extended CC0 downloader now includes:
- `cold-war-missile-silo-and-command-bunker`: 54-model CC0 pack with command capsule interior, consoles, comms equipment, crew spaces and hardened facility components.
- `office-lobby-and-facilities`: 111-model CC0 pack with reception, corridors, stairs, lifts, comms/server room and staff facilities; reusable for military offices and operational spaces.
- Existing `armoured-column-and-field-camp` pack remains available for field structures, command tent, guard posts, fortifications and support props.
- Existing modular bedroom, kitchen and dining assets remain available for barracks sleeping, mess and kitchenette fit-outs.

Important: the new command bunker is a Cold War-inspired generic command interior and the other pieces are modular furnishing/facility assets. They are not a finished modern military headquarters or a fully playable barracks. Room assembly, doors, collision, navigation, access control and interactions must be validated in Godot before describing any building as enterable.

## 2. Military engineering and recovery plant
The Android-conscious download step adds:
- Tevy Bulldozer LOD1 (CC0 1.0), with blade/ripper and named moving parts in the source model.
- Tevy Tracked Excavator LOD1 (CC0 1.0), with articulated boom, stick, bucket and named hydraulic components.
- Innerscene Wheel Loader (CC0).
- Innerscene Crawler Bulldozer with Blade and Ripper (CC0).
- Innerscene Crawler Excavator 20 t (CC0).
- Innerscene Mini Excavator 1.7 t (CC0).

These are source models. Vehicle controllers, operator rigs, hydraulic controls, collision, sounds and repair/recovery gameplay are not implied by download success.

## 3. Rigged civilian characters
The existing eight Vinish.Dev rigged GLBs remain the verified base library (CC BY 4.0; retain the original credit file). They include casual adults, business adults, construction worker, doctor, soldier and runner.
The existing collection does not yet satisfy the full requested occupational and locally styled range. The next character acquisition should add rigged school pupils, teachers, market traders, shopkeepers, mechanics, drivers, health workers and construction crews with Mixamo-compatible skeletons and reusable Idle/Walk/Run clips. Do not present static character meshes as rigged NPCs. Do not treat generic clothing as locally authentic; recolouring, garment design and visual review are required.

## 4. Rural settlements and community facilities
The extended downloader now includes the 91-model CC0 `rural-scavenging-settlements` pack. It supplies modular cottage walls, entry walls, roof sections, sheds, porches, cellars, outhouses, wells, shelters and village props. The existing African Village House and stylized nature kit remain available.
The pack is a modular construction source, not a complete rural community. Schools, clinics, markets, farms, livestock shelters and culturally appropriate household assets still require deliberate sourcing or original construction.

## 5. Modular city infrastructure
The extended downloader now includes:
- `voxel-city-districts`: 171 CC0 models across residential, commercial and civic districts, including modular facades, street grid, shops, offices, town hall and stations.
- `japanese-school-and-city-street`: 46 CC0 modular classroom, school-ground and street assets. Use only generic modular geometry/fittings; replace or remove region-specific signs, motifs and visual details that do not belong in the Republic of KENIYAA.
- `office-lobby-and-facilities`: 111 CC0 office, lobby, corridor and building-facility models.
Existing road, highway, apartment, supermarket, hospital, office, commercial-building, bus shelter, kiosk, airport and interior collections remain available.

The new modular city kit is stylised/voxel and should be used for low-cost secondary districts or as a modular layout reference, not represented as photorealistic hero architecture.

## 6. KENIYAA national flag installations
The download step adds two generic CC0 flagpole source models:
- Innerscene Flag Pole with Generic Flag.
- Grab3D flagpole candidate is intentionally not downloaded unless a verified direct asset URL is added later.

The project-owned master artwork remains `assets/national/keniyaa-national-flag.svg`. The generic flag texture must not be shown as the Republic's flag in-game. The final assembly must use the approved KENIYAA artwork on a two-sided flag mesh, with a mobile-friendly waving animation, and be instantiated at national buildings and on approved official vehicles. A generic flagpole model alone is not a finished national flag installation.

## Download pipeline and validation
- `tools/assets/download_extended_assets.py` downloads only published GLBs whose pack and individual asset explicitly declare CC0 1.0.
- The GitHub Actions workflow downloads the pinned engineering and flagpole models, verifies each binary GLB signature, imports assets with Godot and builds the Android validation APK.
- The workflow's final commit step retains downloaded files under `assets/external/` in the `Repo` branch.
- CI success and repository-tree inspection are required before claiming the binaries have landed. A source manifest or workflow edit is not proof that the assets have been committed.
