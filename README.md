# CITY OF LAWS

**A WORLD WITHOUT LIMITS. A CITY WITH RULES.**

A proprietary, fully offline, single-player 3D open-world Android game set in the fictional Republic of KENIYAA.

## Current development milestone: city navigation and population pass

- Godot 4 project using the Compatibility renderer for scalable mobile graphics.
- Third-person Jaguar controller with keyboard and touchscreen movement, sprint, jump, camera look, interaction and local saves.
- Full-screen immersive Android export preset with landscape orientation and no internet permission.
- Live minimap showing the road grid, Jaguar's position and direction, nearby residents, civic landmarks and the Sunrise Guest House mission destination.
- A seven-by-seven urban street grid with road markings, pavements, facade windows, storefront details, rooftop equipment, street lamps and trees.
- Named locations include Mwangaza Central, City Police Station, Bus Terminal, Mwangaza Market, Mwangaza Clinic, Mwangaza Primary School, City Motor Works and Sunrise Guest House.
- NPC residents have home, work and leisure destinations; their home spawn points and workplace arrival points are placed away from the carriageways.
- NPC nameplates have been removed. Nearby residents can stop, face one another and exchange short visible dialogue bubbles.
- Procedural traffic includes rounded sedan and taxi body silhouettes, glazing, door seams, lights, bumpers, wheels and alloy hubs.
- First mission framework: **A Place to Sleep**, with an objective tracker, interactive dialogue and local save progression.
- Sunrise Guest House has an enterable furnished room and entrance/exit transitions.
- All game content is intended to work offline after installation. No online accounts, cloud services, remote assets or runtime network calls are required.

## Run

Open this repository in Godot 4.3 or newer and run `scenes/main.tscn`.

Desktop controls:
- WASD: move
- Shift: sprint
- Space: jump
- E: interact with an object in front of Jaguar
- Mouse: camera look
- F5: save locally
- Escape: release/capture cursor

On touchscreen devices, the prototype displays on-screen movement, sprint, jump and interaction buttons. Drag on the right side of the screen to look around. The minimap is displayed in the upper-right corner.

## Android and validation status

This remains an early development prototype, not a finished open-world game. The new minimap, NPC routines, dialogue bubbles, building placements and vehicle meshes require a successful current CI run and real-device testing before they can be considered verified.

The character and environment are still procedural development art, not photorealistic final assets. Recorded NPC voice acting, advanced pathfinding, full traffic rules and collision avoidance, expressive facial animation, high-detail authored vehicle and building assets, a much larger world, and deeper mission systems remain outstanding. NPC conversation bubbles are visual dialogue, not recorded speech.

The GitHub Actions workflow imports and launches the Godot project, generates Jaguar's GLB asset and attempts an Android debug APK export. Check the Actions run and its artifact before installing a build. No physical Android device test has been completed.

## Project principles

- Fully playable offline after installation.
- Scalable graphics and balanced optimisation.
- English dialogue and voice-led storytelling, with optional subtitles.
- Free tools and assets with compatible licences.
- Proprietary source code. All rights reserved.

Copyright © 2026 Jaguar023-dev. All Rights Reserved. No licence is granted to copy, modify, distribute, or commercially exploit this code without the copyright holder's written permission.

## Mwangaza City asset integration

The Mwangaza-first production pass now prepares to bundle eight free rigged human characters from Vinish.Dev (CC BY 4.0) and a residential GLB from Mint (CC0 1.0). Asset sources and licence terms are recorded in `assets/external/ASSET_SOURCES.md`. The validation workflow downloads these source assets during development builds and commits them into the project; the released Android game remains fully offline.

Selected residential plots can use the imported textured house model. Ambient residents use imported rigged GLB characters and their Idle/Walk clips when the asset pack is available, with the existing procedural character retained only as a fallback. This is an integration milestone, not a claim that all Mwangaza architecture or characters are complete.

## Mwangaza traffic asset upgrade

The traffic pipeline now fetches twelve free Vinish.Dev vehicle GLBs (CC BY 4.0), retains the source credits, bundles the models in the private repository during CI, and instances matching sedan, taxi, police, hatchback, SUV, pickup, van, truck and bus models in traffic. Their four separate wheel nodes are animated while vehicles move. All downloaded models are included in the Android export; gameplay does not fetch assets from the internet.

## Mwangaza City free asset collection

The curated first collection of free downloadable buildings, vehicles, human characters, street props, road materials, animations and ambience is documented in [CITY_ASSET_COLLECTION_01.md](assets/external/CITY_ASSET_COLLECTION_01.md). It records source links, formats, licence terms, Godot 4 compatibility notes and an integration priority order. Candidates in that manifest are not all imported or runtime-tested yet.
