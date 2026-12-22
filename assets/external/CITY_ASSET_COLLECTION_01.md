# CITY OF LAWS — Mwangaza City Asset Collection 01

Curated source register for free third-party assets. This is a sourcing manifest, not a claim that every candidate has already been downloaded, imported, or tested in the game. Confirm the individual download's current licence and preserve its licence/credit file before shipping.

## Existing assets already recorded in this repository

See [ASSET_SOURCES.md](ASSET_SOURCES.md). The project already records:
- Eight rigged human GLBs from Vinish.Dev (CC BY 4.0), with Idle/Walk/Run.
- Twelve Vinish.Dev low-poly vehicle GLBs (CC BY 4.0).
- Mint 1 Kanal House, Modern Office Building, Modern Commercial Building, and Realistic Modern Car GLBs (CC0 1.0).

These are existing project integrations according to the current asset register; verify the CI/download pipeline and actual imported files before treating them as tested in the latest build.

## Buildings and architecture

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Realistic buildings catalogue (855 models) | https://mint.gg/free-3d-models/style/realistic/buildings | GLB, embedded textures | CC0 1.0, as stated by catalogue | Direct GLB import; inspect each model's scale, UVs, materials and triangle count. |
| Skyscrapers and city buildings (150 models) | https://mint.gg/free-3d-models/collection/skyscrapers-and-city-buildings | GLB | CC0 1.0, as stated by catalogue | Direct GLB import. Models are exterior shells; interiors need separate assets. |
| Poly Haven model library | https://polyhaven.com/models | GLB/glTF and other listed formats | CC0 | Prefer GLB/glTF. Select realistic models individually. |

## Vehicles

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Realistic car collection | https://mint.gg/free-3d-models/style/realistic/cars | GLB with embedded PBR textures | CC0 1.0, as stated by catalogue | Direct GLB import; add collision, wheel pivots, vehicle physics and LODs separately. |
| Realistic modern car | https://mint.gg/free-3d-models/realistic-modern-car | GLB, approx. 19,326 triangles | CC0 1.0 | Good detailed sedan candidate; confirm wheel meshes/pivots before using as a drivable car. |
| Realistic motorcycles and scooters | https://mint.gg/free-3d-models/collection/motorcycles/realistic | GLB | CC0 1.0, as stated by catalogue | Direct GLB import; add wheel pivots and motorcycle physics. |
| Trucks, vans and commercial vehicles | https://mint.gg/free-3d-models/collection/trucks-vans-and-commercial-vehicles/realistic | GLB | CC0 1.0, as stated by catalogue | Direct GLB import; useful for delivery, construction and freight traffic. |
| Existing Vinish.Dev fleet | https://vinish.dev/free-3d-models/low-poly-cars | GLB | CC BY 4.0 | Already listed in ASSET_SOURCES.md. Useful for traffic variety and mobile LODs, but visibly low-poly rather than photorealistic. |

## Human characters

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Eight rigged people (casual, business, builder, soldier, doctor, runner) | https://vinish.dev/free-3d-models/people | GLB, glTF, OBJ, STL; Idle/Walk/Run | CC BY 4.0 | Existing project source. Direct GLB import; attribution required. |
| Quaternius posed background humans | https://quaternius.com/packs/backgroundposedhumans.html | GLB pack | CC0, according to source pack | Static crowd dressing only; not suitable as interactive animated NPCs unless rig/animation is added. |

## Street props

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Street Props Pack (37 props) | https://getassetpack.com/asset/street-props-pack | GLB, FBX, OBJ; PBR texture files | CC BY 4.0; credit MadeByYeshe | GLB preferred. Useful bins, cones, bollards, hydrant, boxes, bench and lamp; stylised/low-poly, not photoreal. |
| Poly Haven Street Lamp 01 | https://polyhaven.com/a/street_lamp_01 | GLB/glTF, Blend, FBX, USD | CC0 | Direct glTF/GLB import; detailed 31K-triangle prop. Make lower-resolution/mobile variant. |
| Poly Haven model library | https://polyhaven.com/models | Per-asset formats | CC0 | Search for realistic outdoor props; validate each model before inclusion. |

## Roads and materials

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Asphalt 033 | https://ambientcg.com/view?id=Asphalt033 | PBR texture ZIP (JPG/PNG map sets; choose 1K or 2K for mobile) | CC0 | Import albedo, normal, roughness and other maps into a Godot StandardMaterial3D. |
| Road 001 | https://ambientcg.com/view?id=Road001 | PBR texture ZIP | CC0 | Useful patched road surface; use tiling and decals for markings. |
| Asphalt 01 | https://polyhaven.com/a/asphalt_01 | PBR texture maps and Blender material | CC0 | Use 1K/2K maps for Android; reserve 4K for close PC shots if needed. |
| Concrete Pavement | https://polyhaven.com/a/concrete_pavement | PBR texture maps and Blender material | CC0 | Suitable for sidewalks and pedestrian paving. |

## Animations

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| Adobe Mixamo animation library | https://www.mixamo.com/ | FBX downloads (character or animation-only options) | Adobe states royalty-free use for personal, commercial and non-profit projects, including games | Import FBX using Godot 4's importer or convert to GLB in Blender. Retarget to the selected humanoid skeleton; test root motion, bone names and animation scale. |
| Existing Vinish.Dev people pack | https://vinish.dev/free-3d-models/people | GLB with Idle/Walk/Run | CC BY 4.0 | Already recorded in ASSET_SOURCES.md; reuse clips before sourcing duplicates. |

## Audio and ambience

| Candidate | Download/source | Format | Licence | Godot 4 assessment |
|---|---|---|---|---|
| City traffic ambience (DataJuggler) | https://freesound.org/people/DataJuggler/sounds/750144/ | WAV, stereo, 44.1 kHz, approx. 48 sec | CC0, as shown on the sound page | Suitable for traffic ambience; download and retain source/author metadata. |
| Footsteps in City (zatar) | https://freesound.org/people/zatar/sounds/652426/ | WAV, stereo, 32 kHz, approx. 3 min | CC0, as shown on the sound page | Useful layered city-footstep bed; split into loops/one-shots and normalise levels. |
| Street and Roads (BigSoundBank) | https://bigsoundbank.com/street-and-roads-s0608.html | Stereo audio, 48 kHz, 16-bit; download format shown on page | CC0 | Useful crossroads ambience; check downloaded file format and loop point. |
| City ambience (Pixabay) | https://pixabay.com/sound-effects/city-city-ambience-9271/ | MP3 | Pixabay Content License | Usable subject to the current Pixabay licence; keep a copy of the licence/source record. |

## Godot 4 import and platform rules

- Prefer binary glTF `.glb` for 3D models. Godot's official documentation recommends glTF 2.0 and supports both `.glb` and `.gltf`: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- FBX can be imported, but prefer GLB when a source provides it. Convert FBX through Blender only when necessary.
- OBJ is for static meshes only; it does not preserve skeletons/animations and has limited material support.
- Textures: create Android-friendly 1K/2K variants; avoid blindly shipping 4K/8K source maps to every device.
- For vehicles, models are not complete vehicle systems. Add wheel pivots, collision shapes, suspension, engine/audio, lights, steering and traffic AI in Godot.
- For NPCs, add collision, navigation, animation state machines, interaction logic, facial/voice content and LODs.
- Convert long ambience to OGG Vorbis for looping/background use; keep short one-shots in WAV when appropriate.
- Keep a separate per-asset record with source URL, author, exact licence, download date, original archive and any modifications.
- Do not ship assets with unclear licences or non-commercial restrictions in the commercial game.
- Do not redistribute third-party source files as a standalone asset pack.
- All final game assets must be bundled locally; no runtime download dependency.

## Priority order for integration

1. Import and verify the existing Mint office/commercial buildings and realistic sedan.
2. Add one realistic residential building and one detailed street prop.
3. Add Asphalt 033, Road 001 and Concrete Pavement at 1K/2K.
4. Add one Mixamo animation set to a project humanoid and verify retargeting.
5. Add the CC0 traffic and city-footstep ambience.
6. Profile the result in Godot's Compatibility renderer on the target Android device before scaling up.


## Collection 02 — Mwangaza streets, local identity and expanded skyline (researched 2026-12-22)

This section adds newly researched candidates. It is still a source register: none of the assets below should be described as imported or tested until the binary files are downloaded, inspected and validated in Godot.

### Roads, kerbs, pavements and drainage

| Candidate | Source | Format / facts | Licence | Integration notes |
|---|---|---|---|---|
| City Kit Roads (72-model GLB convenience pack) | https://eclair-assets.itch.io/city-roads-glb-pack-72-free-cc0-3d-models | 72 GLB road, sidewalk, lamp, bridge and construction pieces; source pack based on Kenney City Kit Roads | CC0, source Kenney licence included | Best modular road-blockout source. Low-poly; use for modular junctions, sidewalks and distant roads, not hero close-ups. |
| Kenney Road Crossroad Path | https://flockbay.com/assets/road-crossroad-path/ | GLB, 276 triangles, 18.7 KB | CC0 1.0 | Lightweight intersection tile; pair with a higher-detail asphalt material. |
| Kenney Road Curve Pavement | https://flockbay.com/assets/road-curve-pavement/ | GLB, 220 triangles, 17 KB | CC0 1.0 | Sidewalk/road corner tile for modular junctions. |
| Four-Lane City Road Section | https://tevy.dev/models/four-lane-city-road-12-m | GLB, 68 triangles, 663 KB; LOD0/1/2 available; worn asphalt, lane lines and concrete gutters/grates | CC0 1.0 | Strong lightweight road-section candidate; verify actual map/mesh appearance and scale. |
| Kerb and Pavement Slab 4 m | https://3dassets.dev/assets/battle-royale-town-and-airfield-pavement-slab-a28a3191 | GLB, 4 × 0.3 × 2.4 m, approx. 1.5K triangles; includes kerb and gully grate | CC0 1.0 | Useful as a modular pavement/kerb/drain unit; test joins and collision. |
| Asphalt 033 | https://ambientcg.com/view?id=Asphalt033 | PBR maps; 1K/2K/4K/8K | CC0 | Photogrammetric granular asphalt; 1K or 2K for Android. |
| Road 001 | https://ambientcg.com/view?id=Road001 | PBR maps; 1K–8K | CC0 | Patched road texture. Use with decals for independently placed markings. |
| Road Lines 033 A/B/C | https://ambientcg.com/view?id=RoadLines033A ; https://ambientcg.com/view?id=RoadLines033B ; https://ambientcg.com/view?id=RoadLines033C | PBR texture sets; 1K–8K | CC0 | Worn/yellow and urban road-line textures. Use selectively as decals or material layers; avoid repeating the whole texture as a road tile. |
| Asphalt Damage Set 001 | https://ambientcg.com/view?id=AsphaltDamageSet001 | PBR decal texture set; 1K–16K | CC0 | Potholes and road-damage overlays; use sparingly with decal meshes/materials. |
| Concrete Pavement | https://polyhaven.com/a/concrete_pavement | PBR maps, 1K–8K | CC0 | Photographic paver texture for sidewalks and pedestrian areas. |
| Worn Asphalt | https://polyhaven.com/a/worn_asphalt | PBR maps | CC0 | Strong close-up road-surface candidate with coarse aggregate and grime. |
| Asphalt 01 | https://polyhaven.com/a/asphalt_01 | PBR maps, 1K–8K | CC0 | Alternate road material for clean and moderately worn sections. |

### Street furniture, bus stops and market objects

| Candidate | Source | Format / facts | Licence | Integration notes |
|---|---|---|---|---|
| Mint realistic street/urban props catalogue (26 models) | https://mint.gg/free-3d-models/collection/street-furniture-and-urban-props/realistic | GLB, generally 6.3K–20K triangles; examples include bus shelter, manhole, street lamps, benches, bins, road barriers, billboards, kiosks and traffic lights | CC0 1.0, as stated by catalogue | High-quality source for hero/near-field props. Select individual assets; profile draw calls and texture memory. |
| Mint city/street props catalogue (76 models) | https://mint.gg/free-3d-models/collection/city-and-street-props | GLB; mix of realistic and low-poly assets | CC0 1.0, as stated by catalogue | Broad catalogue; select realistic models only for close street views. |
| Mint Street Food Kiosk | https://mint.gg/free-3d-models/street-food-kiosk | GLB, 19,108 triangles, 2.2 MB, embedded textures | CC0 1.0 | Good market-side kiosk; recolour and replace signage with fictional Mwangaza vendor branding. |
| Mint Street Food Cart | https://mint.gg/free-3d-models/street-food-cart | GLB, 18,704 triangles, 1.7 MB | CC0 1.0 | Good mobile vendor cart; add produce/food props and local signage. |
| Free Street Props Pack | https://kuro-assets.itch.io/free-low-poly-street-props | 10 GLB/FBX props: bench, lamp, bin, hydrant, mailbox, road sign, traffic light, bus stop, bollard, fountain; 36–272 triangles each | Free personal/commercial use; creator says credit appreciated | Extremely light mobile filler, but stylised. Do not mix prominently with realistic hero assets unless art direction is unified. |
| Street Props Pack by MadeByYeshe | https://getassetpack.com/asset/street-props-pack | 37 props; GLB/FBX/OBJ; PBR textures | CC BY 4.0; credit MadeByYeshe | Existing Collection 01 source; still a useful wider street-dressing set. |
| Kenney Retro Urban Kit damaged road model | https://flockbay.com/assets/road-asphalt-damaged/ | GLB, 24 triangles | CC0 1.0 | Tiny damaged-road mesh for blockout or distant detail, not a photoreal road surface. |
| Kenney/City Kit Industrial and Mini Market convenience packs | https://eclair-assets.itch.io/industrial-city-glb-pack-25-free-cc0-3d-models ; https://eclair-assets.itch.io/mini-market-glb-pack-20-free-cc0-3d-models | 25 industrial GLBs and 20 market/shop GLBs respectively | CC0, original Kenney licence text included | Lightweight stylised filler for distant/background sets and rapid layout. Not the main photoreal asset tier. |

### Kenyan and East African identity

| Candidate | Source | Format / facts | Licence | Integration notes |
|---|---|---|---|---|
| Kenyan Woman in Kitenge Dress | https://mint.gg/free-3d-models/kenyan-woman-in-kitenge-dress | GLB, 19,578 triangles, 3 MB, textured static figure | CC0 1.0 | Specific Kenyan clothing reference and possible static crowd/scene character. The page describes a static mesh; do not assume it is rigged or animated. |
| African Man in Traditional Dress | https://mint.gg/free-3d-models/african-man-in-traditional-dress | GLB, 19,446 triangles, 1.5 MB, textured static figure | CC0 1.0 | Broad African traditional dress, not specifically Kenyan; use only where culturally appropriate and do not treat as generic everyday Kenyan attire. Static model; not a replacement for animated NPC rigs. |
| African Woman in Traditional Dress | https://mint.gg/free-3d-models/african-woman-in-traditional-dress | GLB, 19,018 triangles, approx. 3 MB | CC0 1.0 | Described as West African clothing; not a Kenyan clothing substitute. Potential cultural/event background only. |
| Kenyan Bus / Nganya | https://sketchfab.com/3d-models/kenyan-bus-nganya-ba7429ec5c534804bcf02f88f631dd8b | GLB downloadable on Sketchfab; 20.3K triangles; creator says no textures or interior | CC BY (confirm exact licence deed and attribution on download page) | Promising local minibus silhouette at manageable mesh count, but requires materials, interior, glass, lights and custom Mwangaza livery. Confirm download file before adding. |
| Kibanda / Kiosk / Shop / Duka | https://sketchfab.com/3d-models/kibanda-kiosk-shop-duka-0467cce85fe649a3b69298b95c4d8d8f | Sketchfab model, approx. 308K triangles | CC BY (confirm exact licence deed and attribution on download page) | Strong Kenyan iron-sheet kiosk reference. Far too dense for routine mobile placement as-is; retopologise and create LODs before use. |
| Matatu 254 | https://sketchfab.com/3d-models/matatu-254-292fbdceb43645c4b649f2b3ce1c33c5 | Sketchfab model, approx. 492.9K triangles; author notes no proper interior | Licence not confirmed from the search result | Do not integrate until licence is confirmed. High polycount makes it unsuitable for mobile without major optimisation. |
| Stagecoach Bus Kenya | https://sketchfab.com/3d-models/stagecoach-bus-kenya-01507b499b8b4069840635e2b189b4af | Sketchfab model, approx. 132.6K triangles; author describes it as AI-generated and adjusted | CC BY (confirm exact licence deed and attribution on download page) | Historical Kenyan bus reference, not a current generic matatu. Retopology/LOD required. |
| Wikimedia Commons Matatu on the move photo | https://commons.wikimedia.org/wiki/File:Matatu_on_the_move.jpg | Photo reference | CC BY-SA 4.0 | Visual reference only unless separately downloaded and credited; use to guide fictional matatu colours, proportions and street context. |

**Local identity gap:** free asset search returned one explicitly Kenyan static clothing model and one Kenyan matatu GLB candidate, but not a broad, high-quality, rigged East African everyday wardrobe pack. The current eight rigged Vinish people remain the better animated base. A proper local pass should add original, non-stereotyped clothing variants (everyday shirts/trousers, dresses, workwear, school uniforms, reflective boda/delivery gear, market aprons and contemporary kitenge) to compatible rigs, plus locally researched but fictional shop signs and matatu paintwork. Do not present unrelated West African or ceremonial outfits as typical Kenyan daily clothing.

### Larger residential, commercial and industrial architecture

| Candidate | Source | Format / facts | Licence | Integration notes |
|---|---|---|---|---|
| Realistic apartment buildings catalogue (19 realistic models) | https://mint.gg/free-3d-models/collection/apartment-buildings/realistic | GLB, approx. 18.7K–20K triangles | CC0 1.0 | Good for varied mid-rise residential blocks; choose several distinct silhouettes and create LODs. |
| Modern Apartment Building | https://mint.gg/free-3d-models/modern-apartment-building | GLB, 19,016 triangles, 2 MB | CC0 1.0 | Six-storey block with balconies; strong Mwangaza residential candidate. |
| Realistic skyscraper/city-building catalogue (150 models) | https://mint.gg/free-3d-models/collection/skyscrapers-and-city-buildings | GLB, 166–19,984 triangles | CC0 1.0 | Broad city skyline library; select modern office, apartment, civic and transit shapes. |
| Realistic skyscraper/apartment catalogue (27 models) | https://mint.gg/free-3d-models/collection/skyscrapers/realistic | GLB, approx. 18.6K–20K triangles | CC0 1.0 | Use for distant skyline silhouettes and selected downtown towers. |
| Realistic commercial buildings catalogue (24 models) | https://mint.gg/free-3d-models/collection/commercial-buildings/realistic | GLB, approx. 18.5K–20K triangles | CC0 1.0 | Includes garage, repair workshop, hotel, supermarket, office and parking structures. |
| Realistic warehouse/industrial catalogue (40 models) | https://mint.gg/free-3d-models/collection/warehouses-factories-plants/realistic | GLB, approx. 18.7K–20K triangles | CC0 1.0 | Useful for industrial ward, logistics yards and workshops. |
| Industrial Factory Building | https://mint.gg/free-3d-models/industrial-factory-building | GLB, 18,996 triangles, 2.7 MB | CC0 1.0 | Brick factory with roller shutters, roof skylights and chimneys. |
| Modern Factory Building | https://mint.gg/free-3d-models/modern-factory-building | GLB, 18,728 triangles, 2.2 MB | CC0 1.0 | Low-rise industrial plant with silos and smokestacks. |
| Modern Office Building | https://mint.gg/free-3d-models/modern-office-building | GLB, 19,482 triangles, 2.5 MB | CC0 1.0 | Existing model already recorded in Collection 01; reuse rather than duplicate. |
| Eclair Commercial City GLB Pack | https://eclair-assets.itch.io/ | 41 GLBs listed in creator's pack catalogue | CC0 source pack status should be checked in the pack's own licence/readme before use | Stylised city background assets; useful for skyline density, not photoreal hero buildings. |

### Asset selection and performance guidance

1. **Hero/near-field:** use selected realistic Mint CC0 GLBs, ambientCG/Poly Haven PBR materials, and a few local CC BY models with proper credits and optimisation.
2. **Mid-distance:** use simplified/retopologised versions and 1K–2K textures.
3. **Far skyline:** use low-poly Kenney/Eclair silhouettes, impostors or baked meshes; do not render dozens of 20K-triangle buildings at full detail.
4. **Roads:** build modular straight, corner, T-junction and crossroads pieces; keep collision simple; use PBR tiling for asphalt and decals for worn lane lines, patches and potholes.
5. **Local assets:** the matatu and kibanda models need inspection, material work and LODs. Treat the Kenyan kitenge figure as static until a compatible rig/animation is verified.
6. Keep the game offline by bundling all selected assets; retain original source, creator, licence and modifications in the repo.
