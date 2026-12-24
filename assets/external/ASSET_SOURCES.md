# CITY OF LAWS — third-party asset register

This project is proprietary. Third-party asset files remain under their own licences; including them does not change the licence of the game's original source code.

## Rigged human characters

- **Eight rigged people models** from Vinish.Dev: casual man, casual woman, business man, business woman, construction worker, soldier, doctor and runner.
- Format: GLB; each model includes a humanoid skeleton and Idle, Walk and Run animations.
- Licence: Creative Commons Attribution 4.0 International (CC BY 4.0).
- Required credit: "People models by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0."
- Source and licence: https://vinish.dev/free-3d-models/people
- The original pack's CREDITS.txt is retained alongside the downloaded models when supplied.

## Residential architecture

- **1 Kanal House** by Mint.
- Format: GLB with embedded textures; static mesh.
- Licence: Creative Commons CC0 1.0 Universal.
- Attribution is not required. Source: https://mint.gg/free-3d-models/1-kanal-house
- Direct asset source: https://cdn.mint.gg/owned-artifacts/e01d7a71c3c62bb2fc18bff17a46f7d195cec2bf17cc15c91a57b6727862d0e8

## Road vehicles

- **Twelve low-poly vehicle models** by vinish.dev: race car, sports coupe, family sedan, taxi, police patrol car, hatchback, rally hatchback, SUV, pickup, delivery van, box truck and city bus.
- Format: GLB; approximately 2,479–3,093 triangles per model. Four separate wheel nodes are named Wheel_FL, Wheel_FR, Wheel_RL and Wheel_RR.
- Licence: Creative Commons Attribution 4.0 International (CC BY 4.0).
- Required credit: "Vehicle models by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0."
- Source and downloads: https://vinish.dev/free-3d-models/low-poly-cars
- Original CREDITS.txt is retained with the downloaded models when supplied.

## Integration policy

- External models are downloaded during the offline-development build pipeline and committed into the private repository so the finished Android game does not need internet access.
- Never download assets at game runtime.
- Keep each asset's licence and credit information with the project.
- Inspect imported scale, materials, orientation, skeleton and animation clips before broad deployment.
- Optimise mesh complexity, texture sizes, collision shapes and LODs for Android.

## Additional textured city architecture (Mint)

- **Modern Office Building** by Mint, GLB with embedded PBR textures, 19,482 triangles, CC0 1.0 Universal. Source: https://mint.gg/free-3d-models/modern-office-building
- **Modern Commercial Building** by Mint, GLB with embedded PBR textures, 19,450 triangles, CC0 1.0 Universal. Source: https://mint.gg/free-3d-models/modern-commercial-building
- Direct GLB files are downloaded in CI from Mint's public asset CDN and committed into this repository. Both assets are static and have no runtime network dependency.

## Higher-detail road vehicle (Mint)

- **Realistic Modern Car** by Mint, GLB with embedded PBR textures, 19,326 triangles, CC0 1.0 Universal. Source: https://mint.gg/free-3d-models/realistic-modern-car
- Used as the detailed sedan/hatchback traffic model; the existing Vinish CC BY 4.0 fleet remains for taxis, police, buses, vans, trucks and other vehicle classes.
- Direct GLB is downloaded in CI from Mint's public asset CDN and committed into this repository.


## Modular city road section (Tevy)

- **Four-Lane City Road Section** by Tevy, pinned v1 LOD0 GLB; 16 × 12 m, 68 triangles, approximately 663 KB. Includes worn asphalt, centre/dashed/edge lane markings, concrete gutters and iron drainage grates. LOD1 and LOD2 are also available from the source.
- Licence: Creative Commons CC0 1.0 Universal; free for commercial use.
- Source and pinned download: https://tevy.dev/models/four-lane-city-road-12-m
- Direct GLB: https://tevy.dev/models/four-lane-city-road-12-m/v1/lod0.glb
- CI downloads this asset into `assets/external/roads/four-lane-city-road-12m.glb`; Godot's headless editor import step processes the GLB. The asset is bundled locally and has no runtime network dependency.


## Street furniture and market scene props (Mint)

- **Bus Stop Shelter** by Mint: static GLB, approximately 18,890 triangles, 1.9 MB, embedded textures; CC0 1.0 Universal. Source: https://mint.gg/free-3d-models/bus-stop-shelter. Direct GLB: https://cdn.mint.gg/owned-artifacts/135ca8f584c8edbf710d5bb8fcd0940e06cf64cc5926019d4fe48b31e63e1e63. Intended for the Mwangaza Bus Terminal and selected roadside stops; scale and orientation must be checked in Godot.
- **Street Food Kiosk** by Mint: static GLB, 19,108 triangles, approximately 2.2 MB, one material and three embedded textures; CC0 1.0 Universal. Source: https://mint.gg/free-3d-models/street-food-kiosk. Direct GLB: https://cdn.mint.gg/owned-artifacts/8feb146ce71f240ed78e40e955f34efd4588ef67b0590e3e942bc2c181f8d794. Intended as market/street dressing; branding and local visual details can be customised after import.
- CI downloads both into `assets/external/roads/` so they can be bundled offline. Their presence in the repository does not by itself mean they are instantiated in a live scene.


## Highways, flyovers and airport infrastructure (CC0)

- **Elevated Expressway Straight** by Tevy: pinned GLB v1 LOD0, 30 m span, four lanes on an 18 m deck approximately 10 m above ground, 3,056 triangles, 844 KB, three LODs, CC0 1.0. Source: https://tevy.dev/models/elevated-expressway-straight. Download: https://tevy.dev/models/elevated-expressway-straight/v1/lod0.glb. CI path: `assets/external/roads/elevated-expressway-straight.glb`.
- **Elevated Expressway Ramp** by Tevy: pinned GLB v1 LOD0, 150 m single-lane ramp, 4,818 triangles, 916 KB, three LODs, CC0 1.0. Source: https://tevy.dev/models/elevated-expressway-ramp. Download: https://tevy.dev/models/elevated-expressway-ramp/v1/lod0.glb. CI path: `assets/external/roads/elevated-expressway-ramp.glb`.
- **Highway Overpass** by Tevy: pinned GLB v1 LOD0, two lanes with shoulders, barriers and lamps, 5,108 triangles, 702 KB, three LODs, CC0 1.0. Source: https://tevy.dev/models/concrete-overpass. Download: https://tevy.dev/models/concrete-overpass/v1/lod0.glb. CI path: `assets/external/roads/highway-overpass.glb`.
- **Taxiway Slab 8 m** by 3DAssets.dev: GLB, 8 × 0.515 × 8 m, 1.2K triangles, CC0 1.0. Includes centreline and blue edge lights. Source: https://3dassets.dev/assets/battle-royale-town-and-airfield-taxiway-slab-e6aeb05b. Download: https://cdn.3dassets.dev/assets/28212/v1/model.glb. CI path: `assets/external/roads/airport-taxiway-slab.glb`.
- **Airport Control Tower** by Tevy: pinned v2 GLB LOD0, 19,280 triangles, 2.7 MB, three LODs, CC0 1.0. Source: https://tevy.dev/models/control-tower. Download: https://tevy.dev/models/control-tower/v2/lod0.glb. CI path: `assets/external/buildings/airport-control-tower.glb`.
- **Aircraft Hangar** by Tevy: pinned v2 GLB LOD0, 43,770 triangles, 2.8 MB, three LODs, CC0 1.0. Source: https://tevy.dev/models/aircraft-hangar. Download: https://tevy.dev/models/aircraft-hangar/v2/lod0.glb. CI path: `assets/external/buildings/aircraft-hangar.glb`.
- **Regional Turboprop** by Tevy: pinned v1 GLB LOD1 for mobile-conscious detail, 21,778 triangles, 577 KB, three LODs, CC0 1.0. Source: https://tevy.dev/models/regional-turboprop. Download: https://tevy.dev/models/regional-turboprop/v1/lod1.glb. CI path: `assets/external/vehicles/regional-turboprop-lod1.glb`.

All above are bundled locally by CI for offline use. They are source assets only until imported and deliberately instantiated in a scene. Airport runway length, markings, terminal interior, apron layout, lighting, navigation, access control and aircraft movement still need game-side implementation and testing. Do not scale or place the modular highway pieces until their dimensions and joins are checked in Godot.


## Extended asset library — airport, interiors, aircraft, nature and regional infrastructure

The extended downloader at `tools/assets/download_extended_assets.py` reads each published pack's public manifest, verifies that the pack and individual model declare CC0 1.0, downloads each published GLB from its CDN URL, and records an inventory at `assets/external/packs/ASSET_INVENTORY.json`. It also stores the packs' assembled starter scenes. These files are bundled locally; no game-time network access is used.

### Airport terminal and ground operations

- **Airport Terminal and Ground Operations** by 3DAssets.dev: 62 CC0 GLB models (about 4.7 MB total source library), including check-in, security, baggage handling, apron paving, jet bridge, apron bus, baggage tugs, carts, ground support equipment, crew buildings and terminal fittings. Pack page: https://3dassets.dev/packs/airport-terminal-and-ground-operations. Manifest: https://3dassets.dev/api/v1/packs/airport-terminal-and-ground-operations. Starter scene and individual model CDN URLs are downloaded by the extended downloader.
- **Airport Terminal** by Innerscene: CC0 GLB, 128 × 114.7 m plan and 25.1 m high, with departures hall, glazed concourse, check-in islands and three passenger boarding bridges. Source: https://www.innerscene.com/tools/library/3d-parts/airport-terminal-dac2ab00. Download endpoint: https://www.innerscene.com/api/library/airport-terminal-dac2ab00/download. CI path: `assets/external/buildings/airport-terminal-innerscene.glb`.
- **Runway Segment** by Grab3D: CC0 GLB, 70 × 60 m tileable segment, 1,492 triangles, 2K PBR textures, runway asphalt, markings, shoulders, grass strips and edge lights. Source: https://grab3d.com/models/city/runway/. Direct download: https://grab3d.com/dl/runway/runway.glb. CI path: `assets/external/roads/airport-runway-segment.glb`.
- **Taxiway Slab** and **Apron Paving Tile** by 3DAssets.dev are included in the airport pack; the earlier 8 m taxiway slab remains separately at `assets/external/roads/airport-taxiway-slab.glb`. The runway, taxiway and apron pieces have different markings and should not be substituted for one another.

### Aircraft and airfield

- **Aircraft Fleet and Airfield** by 3DAssets.dev: 86 CC0 models (about 79.9 MB total), including light aircraft, commuter and regional turboprops, narrow-body airliners, business jets, helicopters, aircraft ground equipment, hangars, runway, taxiways, aprons, lighting and airfield infrastructure. Pack page: https://3dassets.dev/packs/aircraft-fleet-and-airfield. Manifest: https://3dassets.dev/api/v1/packs/aircraft-fleet-and-airfield.
- To limit repository and Android import bloat, CI downloads the assembled airfield starter scene and only individual models whose names match the aircraft/airfield/ground-support selection in the downloader; it does not pull all 86 models. All are CC0 1.0.
- Existing Tevy regional turboprop LOD1 remains available at `assets/external/vehicles/regional-turboprop-lod1.glb`. The aircraft fleet adds optional aircraft variants and airport ground-service equipment. Flight physics, passenger operations, collision and taxi/parking logic are game systems still to implement.

### Interiors and enterable buildings

- **Bedroom and Living Room Furniture** by 3DAssets.dev: 55 CC0 GLB models including modular floors/walls, beds, sofas, tables, wardrobes, lamps, curtains and accessories. Pack page: https://3dassets.dev/packs/bedroom-and-living-room-furniture. Manifest: https://3dassets.dev/api/v1/packs/bedroom-and-living-room-furniture.
- **Fitted Kitchen and Bathroom Builder** by 3DAssets.dev: 132 CC0 GLB models for kitchen carcasses, worktops, appliances housings, bathroom fixtures and fittings. Pack page: https://3dassets.dev/packs/fitted-kitchen-and-bathroom-builder. Manifest: https://3dassets.dev/api/v1/packs/fitted-kitchen-and-bathroom-builder.
- **Restaurant Kitchen and Dining Room** by 3DAssets.dev: 143 CC0 GLB models for restaurant seating, dining tables, counters and commercial kitchen equipment. Pack page: https://3dassets.dev/packs/restaurant-kitchen-and-dining. Manifest: https://3dassets.dev/api/v1/packs/restaurant-kitchen-and-dining.
- The extended downloader stores the individual modular models and starter scenes in `assets/external/packs/`. These are construction kits, not automatically completed or interactive building interiors. Door, drawer, appliance and furniture interactions, room collision, navigation and mission triggers require game-side implementation.

### Nature, rural settlements and two-wheelers

- **Stylized Trees and Rocks Kit** by 3DAssets.dev: 49 CC0 models (about 1.6 MB total) including trees, palms, shrubs, grass, ferns, flowers and rocks. Pack page: https://3dassets.dev/packs/stylized-trees-and-rocks-kit. Manifest: https://3dassets.dev/api/v1/packs/stylized-trees-and-rocks-kit.
- **African Village House** by Mint: CC0 GLB, 18,806 triangles, 2.2 MB. Source: https://mint.gg/free-3d-models/african-village-house. Direct GLB: https://cdn.mint.gg/owned-artifacts/1a92f6aa456a0622a292d19de7430476b91441eefe1d049a52bbfb16933ce147. CI path: `assets/external/buildings/african-village-house.glb`. It is a single rural building asset, not a full village set.
- **Motor Scooter** by Tevy: CC0, three LODs; CI takes LOD1 (12,072 triangles) for mobile. Source: https://tevy.dev/models/motor-scooter. Download: https://tevy.dev/models/motor-scooter/v1/lod1.glb. CI path: `assets/external/vehicles/motor-scooter-lod1.glb`.
- **Road Motorcycle** by Innerscene: CC0 GLB, 0.8 × 2.1 × 1.4 m; static display model, no riding animation or physics. Source: https://www.innerscene.com/tools/library/3d-parts/road-motorcycle-f2519759. Download endpoint: https://www.innerscene.com/api/library/road-motorcycle-f2519759/download. CI path: `assets/external/vehicles/road-motorcycle.glb`.
- The scooter and motorcycle are base models for boda-boda variants; rider, helmet, passenger, cargo box, local decals, wheel physics and traffic behaviour must be added in-game.

### Bridges and tunnels

- **Tunnel Portal** by Tevy: CC0, pinned LOD0 GLB. Source: https://tevy.dev/models/tunnel-portal. Download: https://tevy.dev/models/tunnel-portal/v1/lod0.glb. CI path: `assets/external/roads/tunnel-portal.glb`.
- **Steel Truss Bridge** by Tevy: CC0, pinned LOD0 GLB. Source: https://tevy.dev/models/steel-truss-bridge. Download: https://tevy.dev/models/steel-truss-bridge/v1/lod0.glb. CI path: `assets/external/roads/steel-truss-bridge.glb`.

### Kenyan transport and character limitations

- The existing Vinish.Dev vehicle pack supplies a general bus and cars, and the new CC0 motorcycle/scooter assets provide two-wheel bases. A dedicated Kenyan matatu/nganya with authentic interior, custom paintwork, LED/signage and passenger layout has not yet been added as a verified downloadable binary. The Sketchfab Kenyan Bus/Nganya reference is CC BY but has no textures/interior and must be manually downloaded/verified before inclusion: https://sketchfab.com/3d-models/kenyan-bus-nganya-ba7429ec5c534804bcf02f88f631dd8b.
- Existing Vinish.Dev rigged people remain the animation base (Idle/Walk/Run). The new CC0 character catalog models are not automatically suitable for the existing rig or NPC animation pipeline. Kenyan everyday clothing (shirts, trousers, dresses, school uniforms, workwear, market aprons, boda rider gear and contemporary kitenge) still needs compatible rigged variants, retargeting and validation. Do not use ceremonial or West African traditional dress as generic everyday Kenyan clothing.
- The asset pipeline downloads models; it does not certify that every model is photorealistic, collision-ready, correctly scaled for the player, optimised for mobile, placed in a game scene, or interactive. The Godot import/build workflow is the next validation gate. Large airport and residential areas should be split into streamed regional scenes/chunks to preserve Android performance.


## Additional CC0 aviation, weapons and combat prop libraries

- **Battle Royale Town and Airfield** — 83 individual CC0 1.0 GLBs plus starter scene. Includes modular hangar/control-tower/runway/taxiway/airfield parts, a light utility helicopter, airport ground-support vehicles, props, and original generic weapon/gear models. Downloaded into `assets/external/packs/battle-royale-town-and-airfield/`. Source: https://3dassets.dev/packs/battle-royale-town-and-airfield
- **FPS Guns and Shooting Range** — 105 individual CC0 1.0 GLBs plus starter scene. Includes original generic firearm models, modular attachments, range and gunsmith props. Models are static or use rigid node-transform clips; weapon gameplay, hand rigs, firing/reload logic and collision are separate implementation tasks. Downloaded into `assets/external/packs/fps-weapon-set-and-firing-range/`. Source: https://3dassets.dev/packs/fps-weapon-set-and-firing-range
- **Aircraft Fleet and Airfield expansion** — aircraft filter expanded to include planes/jets, helicopters, gliders and sailplanes; individual models are retained locally with CC0 inventory metadata. Source: https://3dassets.dev/packs/aircraft-fleet-and-airfield
- **Light Helicopter** — CC0 Tevy model, LOD1 variant added for mobile-friendly visual use. Rotor/door animations are asset-level only; flight physics and cockpit interaction remain game systems. Source: https://tevy.dev/models/light-helicopter

All downloaded assets are bundled locally for offline use. Download/import success does not imply that every model has already been placed in a playable scene or that weapon/flight mechanics are implemented.


## Government, police, military and specialist security collection

- **Tanks, Military Vehicles and Field Camp** by 3DAssets.dev: 74 CC0 GLB models (about 3.5 MB total), including twelve original armoured vehicle designs, recovery vehicle with crane, towed/emplaced equipment, tents, guard tower, lifting-barrier gate, modular walls, trenches, fortifications and supplies. No national insignia or real-world model names. Pack page: https://3dassets.dev/packs/armoured-column-and-field-camp. Manifest: https://3dassets.dev/api/v1/packs/armoured-column-and-field-camp. Starter scene: https://cdn.3dassets.dev/assets/23739/v1/model.glb. Downloaded by the extended downloader into `assets/external/packs/armoured-column-and-field-camp/`. CC0 1.0 Universal.
- **Vinish.Dev military vehicles**: four original textured models — Main Battle Tank, 8x8 Armoured Carrier, 4x4 Patrol Vehicle and 6x6 Cargo Truck. Turrets, guns and wheels are separate named nodes; metre scale; approximately 16,283–24,159 triangles each. Source: https://vinish.dev/free-3d-models/military-vehicles. ZIP: https://models.vinish.dev/military/military.zip. Licence: CC BY 4.0; preserve the included `CREDITS.txt` and credit Vinish.Dev.
- **SWAT Armored Truck** by Mint: CC0 static GLB, 19,444 triangles, embedded textures. Source: https://mint.gg/free-3d-models/swat-armored-truck. CI path: `assets/external/security/police/swat-armored-truck.glb`.
- **Armored Security Van** by Mint: CC0 static GLB, 19,306 triangles, embedded textures. Source: https://mint.gg/free-3d-models/armored-security-van. CI path: `assets/external/security/police/armored-security-van.glb`.
- **Police Patrol Helicopter** by Mint: CC0 static GLB, 18,818 triangles, embedded textures. Source: https://mint.gg/free-3d-models/police-helicopter. CI path: `assets/external/security/police/police-patrol-helicopter.glb`.
- **Armored Black SUV** by Mint: CC0 static GLB, 19,086 triangles, embedded textures; suitable as an unmarked or executive security SUV after custom fictional livery. Source: https://mint.gg/free-3d-models/armored-black-suv. CI path: `assets/external/security/government/armored-black-suv.glb`.
- **Armored Personnel Carrier** by Mint: CC0 static GLB, 19,454 triangles, embedded textures. Source: https://mint.gg/free-3d-models/armored-personnel-carrier. CI path: `assets/external/security/military/armored-personnel-carrier.glb`.
- **Army Cargo Truck** by Mint: CC0 static GLB, 19,680 triangles, embedded textures. Source: https://mint.gg/free-3d-models/army-cargo-truck. CI path: `assets/external/security/military/army-cargo-truck.glb`.

The workflow downloads and validates these models as binary glTF files and keeps them local for offline play. CC0 assets need no attribution; Vinish.Dev models require CC BY 4.0 credit. The Mint vehicles are static meshes, so wheels, doors, rotors, turrets, collisions, vehicle handling, occupants and LODs still need to be added or implemented. Downloading an asset does not mean it is already placed in the game world.


## Specialist police fleet and public safety facilities

- **Police Patrol Car** by Tevy: CC0 1.0, three LODs, 56,738 triangles at LOD0 and 5,517 at LOD2; named wheels, steering, doors, bonnet and boot. Pinned downloads: `https://tevy.dev/models/police-car/v1/lod0.glb`, `https://tevy.dev/models/police-car/v1/lod1.glb`. Sources: https://tevy.dev/models/police-car. Stored in `assets/external/security/police/`.
- **Police Motorcycle** by Mint: CC0 1.0, static GLB with embedded textures, 19,644 triangles. Source: https://mint.gg/free-3d-models/police-motorcycle. Stored as `assets/external/security/police/police-motorcycle.glb`.
- **Police SUV with generic livery** by Innerscene: CC0 1.0, textured GLB at real-world scale (about 5.16 × 2.35 × 2.07 m). Source: https://www.innerscene.com/tools/library/3d-parts/police-suv-with-generic-livery-76e4ca9b. Stored as `assets/external/security/police/police-suv.glb`.
- **Police Station** by Tevy: CC0 1.0, three LODs; 15,576 triangles at LOD0 and 716 at LOD2. Includes a fenced yard, secure garage/sally port, sliding gate and roller shutters. Exterior model; interior gameplay rooms still need to be built. Source: https://tevy.dev/models/police-station. Stored as `assets/external/security/facilities/police-station-lod1.glb`.
- **Military Guard Tower** by Tevy: CC0 1.0, three LODs; includes separate searchlight and barrier boom parts. Source: https://tevy.dev/models/military-guard-tower. Stored as `assets/external/security/facilities/military-guard-tower-lod1.glb`.
- **Fire Station** by Tevy: CC0 1.0, three LODs and three bay doors. Included for the wider public emergency-services district. Source: https://tevy.dev/models/fire-station. Stored as `assets/external/security/facilities/fire-station-lod1.glb`.

All the above are downloaded by CI into local project folders and checked for the GLB file signature. The police car has separate moving-part nodes and multiple LODs; the police motorcycle and SUV are static source meshes. The station and guard tower are exterior/structure assets, not finished enterable interiors. They still require collision setup, interaction triggers, fictional Republic of KENIYAA branding, and placement in streamed world districts.

**Still not sourced as complete, verified free assets:** a purpose-built presidential stretch limousine/motorcade pack, military barracks and command HQ with enterable interiors, military engineering plant, and a full specialist police equipment set. The generic executive SUV is not a limousine. Do not substitute paid assets or claim these gaps are filled.


## Defence compound and barracks additions

- **Army Base** by Mint: CC0 1.0 static GLB, 19,810 triangles, 3.4 MB. Small compound with a two-storey structure, watchtower and perimeter walls. Source: https://mint.gg/free-3d-models/army-base. Stored as `assets/external/security/military/army-base.glb`.
- **Military Barracks Building** by Mint: CC0 1.0 static GLB, 19,032 triangles, 1.8 MB, embedded textures. Source: https://mint.gg/free-3d-models/military-barracks-building. Stored as `assets/external/security/military/military-barracks-building.glb`.

Both are placed as static exterior models in the outer defence district by `scripts/world.gd`. They are visual source meshes, not yet walkable/enterable structures; collision, interior rooms, barracks NPC schedules and military base interactions remain separate implementation work.


## Executive motorcade and specialist response personnel

- **Black Stretch Limousine** by Mint: CC0 1.0 static GLB, 19,684 triangles, black formal stretch-limo silhouette. Source: https://mint.gg/free-3d-models/black-stretch-limousine. Stored as `assets/external/security/government/black-stretch-limousine.glb`. This is a generic limousine, not a purpose-built armoured presidential limousine.
- **SWAT Police Officer** by Mint: CC0 1.0 static GLB, 19,984 triangles, tactical helmet, visor, plated vest and utility gear. Source: https://mint.gg/free-3d-models/swat-police-officer. Stored as `assets/external/security/police/swat-police-officer.glb`.
- **Riot Police Officer** by Mint: CC0 1.0 static GLB, 19,462 triangles, shield and baton visual equipment. Source: https://mint.gg/free-3d-models/riot-police-officer. Stored as `assets/external/security/police/riot-police-officer.glb`.
- **Special Forces Soldier** by Mint: CC0 1.0 static GLB, 19,148 triangles, dark tactical gear and helmet-mounted night-vision prop. Source: https://mint.gg/free-3d-models/special-forces-soldier. Stored as `assets/external/security/military/special-forces-soldier.glb`.
- **Riot Shield** by 3DAssets.dev: CC0 1.0, 964 triangles, static shield with vision port and rear grip. Source: https://3dassets.dev/assets/tactical-shooter-hill-town-riot-shield-dbe37eaa. Direct model: https://cdn.3dassets.dev/assets/27562/v1/model.glb. Stored as `assets/external/security/police/equipment/riot-shield.glb`.

These are static visual models, not rigged/animated personnel. The existing rigged character library remains the source for walking NPCs; tactical models need rigging/animation or should be used as scene props until that work is done. The limousine needs a driveable vehicle controller, door/seat interactions, collision and convoy AI before it can function as a playable motorcade.


## Operational Mwangaza railway (CC0 1.0)

- **Diesel Locomotive** by Tevy: standard-gauge 20 m road-switcher, named bogies/wheelsets and cab doors; LOD1 GLB (21,272 triangles). Source: https://tevy.dev/models/diesel-locomotive. Pinned download: https://tevy.dev/models/diesel-locomotive/v1/lod1.glb. Bundled at `assets/external/vehicles/diesel-locomotive-lod1.glb`.
- **Passenger Coach** by Tevy: standard-gauge 26 m passenger coach with a seated saloon interior, named bogies/wheelsets and passenger doors; LOD1 GLB (24,552 triangles). Source: https://tevy.dev/models/passenger-coach. Pinned download: https://tevy.dev/models/passenger-coach/v1/lod1.glb. Bundled at `assets/external/vehicles/passenger-coach-lod1.glb`.
- **Railway Track, Straight** by Tevy: standard-gauge track on concrete sleepers and ballast; LOD2 GLB (308 triangles). Source: https://tevy.dev/models/rail-track-straight. Pinned download: https://tevy.dev/models/rail-track-straight/v1/lod2.glb. Bundled at `assets/external/roads/rail-track-straight-lod2.glb`.
- **Country Railway Station** by Tevy: brick station with waiting room, benches, ticket window, canopy and named door components; LOD2 GLB (5,176 triangles). Source: https://tevy.dev/models/railway-station. Pinned download: https://tevy.dev/models/railway-station/v2/lod2.glb. Bundled at `assets/external/buildings/railway-station-lod2.glb`.
- All four assets are CC0 1.0 Universal. CI downloads and validates them into the local project; gameplay has no runtime network dependency. The passenger coach's authored seated saloon is used as the walk-in interior, with a collision-backed aisle and player boarding/exit interaction.
