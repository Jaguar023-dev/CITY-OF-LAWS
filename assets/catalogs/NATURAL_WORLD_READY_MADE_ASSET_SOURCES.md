# Natural World — Ready-Made Asset Acquisition Register

Status: SOURCES VERIFIED; binary assets NOT YET DOWNLOADED OR COMMITTED.
Repository: CITY-OF-LAWS, branch Repo.
Target engine: Godot 4.x, Compatibility renderer; Android-first.

All 3DAssets.dev packs below declare CC0 1.0 Universal. The pack manifests expose individual GLB CDN URLs and a starter-scene GLB. Use the individual models for production integration; starter scenes are useful for inspection only and must not be dropped wholesale into the live world without checking scale, placement and performance.

## Selected ready-made packs

| Pack | Models | Declared size | Intended use | Source / manifest |
|---|---:|---:|---|---|
| Snow, Ice and Mountain Nature | 85 | 8.6 MB | Mountain/ridge/scree/stream modules and alpine geology. Adapt snow assets selectively; this is not a tropical/African biome pack. | https://3dassets.dev/packs/alpine-and-arctic-biomes — https://3dassets.dev/api/v1/packs/alpine-and-arctic-biomes |
| Lighthouse and Rocky Coast | 54 | 1.9 MB | Modular coast, cliffs, rock shelves, shingle beach, tide pools, sea planes, slipway, jetty, rowing boat and shoreline props. Static water/foam; no people or animals. | https://3dassets.dev/packs/lighthouse-and-rocky-coast — https://3dassets.dev/api/v1/packs/lighthouse-and-rocky-coast |
| Quiet Lake Fishing | 26 | 1.5 MB | Freshwater fish, rowboat, modular dock, tackle and shoreline details; includes an assembled opaque-water lakeside scene. Static models. | https://3dassets.dev/packs/quiet-lake-fishing — https://3dassets.dev/api/v1/packs/quiet-lake-fishing |
| Coral Reef and Underwater Scenery | 90 | 9.5 MB | Coral forms, seabed ecology, reef walls and wreck fragments. Sea-life models are static studies on integral bases, not animated. | https://3dassets.dev/packs/underwater-reef-worlds — https://3dassets.dev/api/v1/packs/underwater-reef-worlds |
| Ocean Animals: Whales, Sharks and Fish | 44 | 4.9 MB | Open-water whales, sharks, fish and deep-sea fauna; static metre-scale models, requiring our own swim/animation behaviour. | https://3dassets.dev/packs/open-ocean-and-deep-sea-life — https://3dassets.dev/api/v1/packs/open-ocean-and-deep-sea-life |
| Ocean Giants: Whales, Dolphins, Sharks and Reef Life | 42 | 11.1 MB | Dolphins, whales, reef sharks, rays, turtles, seahorses, penguins, seals and jellyfish. Static models; check overlap against the 44-model ocean pack before importing duplicates. | https://3dassets.dev/packs/ocean-giants-kit |

## Additional low-poly countryside collection (optional)

Nature & Countryside Low Poly 3D Models — 65 GLBs, 4.5 MB, CC0 1.0. Includes tropical trees, palms, banana plants, grass, reeds, rocks, bridges, a dam, tunnel pieces, a waterfall with plunge pool, pond with reeds/lily pads/pier, and mountain/jungle buildings. Its retro 64-bit low-poly art direction may not match every existing scene; inspect previews before adding.
- Pack: https://kkyqr.itch.io/nature-countryside-low-poly-3d-models
- ZIP named nature-countryside-low-poly-3d-models-full.zip, linked on the pack page.

## Important integration constraints

1. Do not describe any listed asset as present in the repository until the GLB bytes are downloaded, validated, and committed.
2. Preserve source pack, asset slug/title, source URL, licence URL, file size and SHA-256 in a manifest.
3. Check duplicate geometry and style before adding overlapping ocean-fauna packs.
4. Godot must generate its own .glb.import sidecars through a real editor import; never fabricate sidecars.
5. Static aquatic models are not animated wildlife. Add animation/AI only as a separate validated implementation.
6. GLB scene props are not terrain systems. Build/retain continuous traversable terrain, collision, water surfaces, shoreline transitions, navigation, swimming/diving and Android LOD separately.
7. Avoid importing snowy alpine vegetation into warm KENIYAA biomes unless it is appropriate for high-altitude regions.
8. Keep assets under assets/external/packs/natural_world/<pack-slug>/ and update the master index, inventory and source credits after verified acquisition.

## Acquisition summary

The six selected CC0 packs above advertise 341 model entries in total (before duplicate filtering). Their combined declared pack sizes are approximately 37.5 MB. This is a source shortlist, not a claim that 341 assets have already been downloaded or integrated.
