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
