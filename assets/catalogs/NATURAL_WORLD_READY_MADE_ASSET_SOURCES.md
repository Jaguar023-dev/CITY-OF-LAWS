# Natural World — Ready-Made Asset Acquisition Register

Status: SOURCE CATALOGUED; binary assets are NOT YET in the repository.
Repository: CITY-OF-LAWS, branch Repo.
Target: Godot 4.x, Compatibility renderer, Android-first.

## Direct GLB downloads verified

These are actual direct CDN GLB files exposed by the source pack manifests. They can be downloaded as binary .glb files; they are not merely preview images. The pack manifests declare CC0 1.0 Universal (no attribution required). These packs are AI-assisted/generated according to their source manifests; inspect them before production use.

| Asset collection / ready-made scene | Models in pack | Pack size | Direct GLB download | Source / licence |
|---|---:|---:|---|---|
| Snow, Ice and Mountain Nature — Timberline slope starter scene | 85 | 8.6 MB | https://cdn.3dassets.dev/assets/21062/v1/model.glb | https://3dassets.dev/packs/alpine-and-arctic-biomes · CC0 |
| Lighthouse and Rocky Coast — Light Station and Rocky Point | 54 | 1.9 MB | https://cdn.3dassets.dev/assets/36636/v1/model.glb | https://3dassets.dev/packs/lighthouse-and-rocky-coast · CC0 |
| Quiet Lake Fishing — Quiet Lake: A Morning on the Dock | 26 | 1.5 MB | https://cdn.3dassets.dev/assets/22423/v1/model.glb | https://3dassets.dev/packs/quiet-lake-fishing · CC0 |
| Coral Reef and Underwater Scenery — Reef wall with swim-through | 90 | 9.5 MB | https://cdn.3dassets.dev/assets/7075/v1/model.glb | https://3dassets.dev/packs/underwater-reef-worlds · CC0 |
| Ocean Animals — Pelagic water column | 44 | 4.9 MB | https://cdn.3dassets.dev/assets/5901/v1/model.glb | https://3dassets.dev/packs/open-ocean-and-deep-sea-life · CC0 |

Manifest endpoints (contain individual asset records, per-model direct CDN URLs and download links):
- https://3dassets.dev/api/v1/packs/alpine-and-arctic-biomes
- https://3dassets.dev/api/v1/packs/lighthouse-and-rocky-coast
- https://3dassets.dev/api/v1/packs/quiet-lake-fishing
- https://3dassets.dev/api/v1/packs/underwater-reef-worlds
- https://3dassets.dev/api/v1/packs/open-ocean-and-deep-sea-life

Important: the table's direct GLB is the assembled starter scene for each pack, not the complete set of separate individual model files. Use the manifest endpoint to enumerate and download the individual GLBs for production integration. Do not substitute a starter scene for a proper modular world build.

## Direct individual river GLBs

These two individual Kenney Nature Kit models have direct public GLB URLs, are small, and are declared CC0-1.0. They are modular low-poly river ground pieces, not a realistic flowing-water simulation.

| Model | Format / size | Direct GLB | Source |
|---|---|---|---|
| Ground River Straight | GLB, about 7 KB, 62 triangles | https://3d.verdagris.com/assets/ground-river-straight/model.glb | Kenney Nature Kit, CC0-1.0 — https://3d.verdagris.com/assets/ground-river-straight |
| Ground River Cross | GLB, about 8 KB, 82 triangles | https://3d.verdagris.com/assets/ground-river-cross/model.glb | Kenney Nature Kit, CC0-1.0 — https://3d.verdagris.com/assets/ground-river-cross |

## Downloadable full pack

**Nature & Countryside Low Poly 3D Models** — 65 GLB models, 4.5 MB, CC0 1.0. Includes tropical trees, palms, banana plants, grass, reeds, rocks, bridges, a dam, tunnel pieces, a waterfall and plunge pool, pond with reeds/lily pads/pier, and mountain/jungle buildings. Models are generally very low polygon (many below 200 triangles), but use a retro 64-bit low-poly style; inspect for style consistency before inclusion.
- Download page: https://kkyqr.itch.io/nature-countryside-low-poly-3d-models
- Archive filename: nature-countryside-low-poly-3d-models-full.zip
- Download page lists the archive as free / name-your-own-price and CC0 1.0.

## Existing repository assets to reuse

The repository already contains the 50-model stylized-trees-and-rocks-kit (trees, palms, boulders, cliff block, grass, shrubs, ferns, rocks, ground cover) and rural/city environment packs. Do not redownload duplicates. Check:
- assets/external/packs/stylized-trees-and-rocks-kit/
- assets/external/packs/rural-scavenging-settlements/
- assets/external/packs/ASSET_INVENTORY.json
- assets/catalogs/MASTER_ASSET_COLLECTION_INDEX.md

## What each collection actually provides

- Mountain pack: modular mountain/tundra scenery, ridge, scree and stream modules; not a complete terrain heightmap or tropical mountain biome.
- Coast pack: modular rock shelf, shingle beach, cliff backdrop, tide pools, sea plane, slipway, jetty, rowing boat and coastal props. Water/foam are static.
- Lake pack: freshwater fish, rowboat, dock, tackle and shoreline props; the assembled scene uses opaque static water.
- Reef pack: coral, seabed, reef-wall modules and wreck fragments. Marine-life models are static studies, not rigged/animated creatures.
- Ocean pack: whales, sharks and fish as static metre-scale models; swimming animation and AI are not included.
- Kenney river pieces: static modular river ground tiles only; no flow, depth, current or water shader.
- Countryside pack: low-poly nature, road/bridge/dam pieces, pond and waterfall models; inspect style before mixing with other assets.

## Acquisition and integration rules

1. A URL in this catalogue means downloadable at source, NOT already downloaded or committed to this repository.
2. When acquiring, save under assets/external/packs/natural_world/<pack-slug>/.
3. Store original source URL, pack name, individual model slug/title, licence URL, source file size and SHA-256 in the manifest.
4. Enumerate individual assets from each JSON manifest; prefer modular individual models over only importing assembled starter scenes.
5. Check duplicate fauna between the ocean packs before downloading both.
6. Validate GLB opens, geometry, materials, scale, textures, and Godot 4 import. Let Godot generate real .glb.import sidecars; never fabricate them.
7. Static animal models do not count as functioning wildlife. Rig/animate and implement behaviour separately if needed.
8. Props and scene tiles do not replace continuous terrain, collision, water simulation, swimming/diving, navigation or Android LOD.
9. Select warm-climate vegetation for most of KENIYAA; reserve snow/alpine assets for plausible high-altitude regions.
10. Update ASSET_INVENTORY.json, ASSET_SOURCES.md, ASSET_CREDITS.md, and MASTER_ASSET_COLLECTION_INDEX.md only after actual files have been acquired and verified.

## Summary

Five starter-scene GLB files have direct CDN links, two separate river GLBs have direct public links, and one full 65-model CC0 ZIP pack is available from its download page. The five 3DAssets.dev packs list 299 models total (85 + 54 + 26 + 90 + 44); these are pack totals, not the number of models contained in the five starter-scene downloads. No binary asset download or repository import is claimed by this catalogue.
