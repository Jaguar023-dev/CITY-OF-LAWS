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
