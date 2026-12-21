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


## Mwangaza civic buildings and savanna vegetation (Mint)

- **Police Station Building**: realistic two-storey civic building, 19,730 triangles, 3 embedded textures, CC0 1.0. Source: https://mint.gg/free-3d-models/police-station-building
- **Bus Station**: glass-roofed waiting shelter with benches and kiosk, 19,824 triangles, 3 embedded textures, CC0 1.0. Source: https://mint.gg/free-3d-models/bus-station
- **Savanna Acacia Tree**: detailed tree for near-field landscaping, 19,546 triangles, 3 embedded textures, CC0 1.0. Source: https://mint.gg/free-3d-models/savanna-acacia-tree
- **Low-Poly Savanna Acacia Tree** by Kenney: 215 triangles, CC0 1.0; used only for distant vegetation LOD. Source: https://mint.gg/free-3d-models/low-poly-savanna-acacia-tree
- All four GLBs are downloaded in CI and bundled locally. The finished game has no runtime asset downloads.

## Ready-made playable protagonist model

- **Man Base Mesh — rigged Walk/Run version** from Grab3D.
- Format: GLB with PBR textures, humanoid rig and Walk/Run animation takes; intended as the ready-made playable protagonist base.
- Licence: CC0 1.0 Universal, free for commercial use and modification.
- Source and download: https://grab3d.com/models/characters/man-base-character/
- Direct rigged GLB: https://grab3d.com/dl/man-base-character-rigged/man-base-character-rigged.glb
- This model is a neutral adult male in a T-shirt and shorts, not a bespoke African character sculpt. It is a practical ready-made first playable protagonist; appearance must be visually reviewed in Unity before acceptance.

## High-detail ready-made Mwangaza NPCs (Grab3D)

The first Mwangaza crowd uses eight separately dressed, rigged human characters from Grab3D:
- Businessman, Business Woman, Casual Man, Casual Woman, Doctor, Construction Worker, Police Officer and Judge.
- GLB with embedded PBR textures, humanoid skeleton, Idle/Walk/Run animation takes.
- Licence: CC0 1.0 Universal; free for commercial use, modification and redistribution, no attribution required.
- Sources: https://grab3d.com/models/characters/businessman/ ; https://grab3d.com/models/characters/business-woman/ ; https://grab3d.com/models/characters/man/ ; https://grab3d.com/models/characters/woman/ ; https://grab3d.com/models/characters/doctor/ ; https://grab3d.com/models/characters/construction-worker/ ; https://grab3d.com/models/characters/police-officer/ ; https://grab3d.com/models/characters/judge/
- Direct rigged GLBs are downloaded during CI and committed to the private repository; no runtime internet access.
- High-detail meshes are deliberately selected for closer human appearance. Their mobile GPU cost must be measured and LOD/mesh optimisation may be needed before final release.


## Expanded Mwangaza civic district and regional aviation (Mint CC0)
- **Hospital Building**: realistic multi-storey hospital with rooftop helipad, 19,690 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/hospital-building
- **Brick Fire Station**: emergency-services building, 19,362 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/brick-fire-station
- **Modern School Building**: two-storey education building, 18,934 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/modern-school-building
- **Modern Apartment Building**: six-storey residential block with balconies, 19,016 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/modern-apartment-building
- **Hotel Building**: eight-storey hotel, 19,330 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/hotel-building
- **Airport Terminal Building**: glass-fronted terminal with jet bridges, 18,626 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/airport-terminal-building
- **Air Ambulance Helicopter**: static realistic CC0 helicopter model, 19,324 triangles and 3 embedded textures. Source: https://mint.gg/free-3d-models/air-ambulance-helicopter
- **Commercial Passenger Airliner**: static realistic CC0 passenger aircraft, 19,904 triangles and 3 embedded textures. Source: https://mint.gg/free-3d-models/commercial-passenger-airliner
- Direct GLB files are staged and committed by CI for offline use. Aircraft are static scene assets; flight controls, rotor animation, airport operations and air traffic are not yet implemented.


## Mwangaza emergency response vehicles (Mint CC0)
- **White Ambulance**: realistic emergency van with red side stripe and emergency light bar, 19,396 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/white-ambulance
- **Heavy Rescue Fire Truck**: realistic heavy rescue fire engine with crew cab, equipment lockers and roof light bars, 19,290 triangles and 3 embedded textures. CC0 1.0. Source: https://mint.gg/free-3d-models/heavy-rescue-fire-truck
- Both are staged into the offline vehicle library and placed at the hospital ambulance bay and fire station respectively.


## Mwangaza city expansion and interiors (Mint CC0 1.0)
- **Courthouse Building**: realistic stone civic court building, 18,826 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/courthouse-building
- **Neoclassical Bank Building**: realistic bank facade, 18,748 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/neoclassical-bank-building
- **Supermarket with Parking Lot**: realistic retail building and parking scene, 19,992 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/supermarket-with-parking-lot
- **Petrol Pump Station**: realistic fuel station with pumps and canopy, 19,614 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/petrol-pump-station
- **Public Library Building**: realistic civic library, 18,874 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/public-library-building
- **City Hall Building**: realistic civic headquarters, 18,760 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/city-hall-building
- **Police Station Interior**: cutaway police reception and holding-cell layout, 18,786 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/police-station-interior
- **Courtroom Interior**: cutaway courtroom diorama, 19,496 triangles, 3 embedded textures. Source: https://mint.gg/free-3d-models/courtroom-interior
- All models are static GLBs with embedded textures and CC0 1.0 rights. Interiors are currently placed as cutaway layout previews; not yet connected to enterable building shells.


## Mwangaza hospital interiors (Mint CC0 1.0)
- **Hospital Room Interior**: patient bed, monitoring equipment and bedside chair, 18,842 triangles with 3 embedded textures. Source: https://mint.gg/free-3d-models/hospital-room-interior
- **Doctor Consultation Room**: cutaway consultation room with desk, seating, sink and mirror, 19,224 triangles with 3 embedded textures. Source: https://mint.gg/free-3d-models/doctor-consultation-room
- Both are static, embedded-texture CC0 GLBs, staged offline and connected to hospital entrance portals as separate room layouts.
