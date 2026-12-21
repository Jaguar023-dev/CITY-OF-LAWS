# CITY OF LAWS

**A WORLD WITHOUT LIMITS. A CITY WITH RULES.**

A proprietary, fully offline, single-player 3D open-world Android game set in the fictional Republic of KENIYAA.

## Current development milestone: first mission prototype

- Godot 4 project using the Compatibility renderer for broad desktop and mobile device support.
- Jaguar third-person controller with a detailed procedural character, facial features, clothing, backpack, articulated limbs and a basic walk cycle, alongside walking, sprinting, jumping, camera look and interaction.
- Procedural Mwangaza City streets with lane markings, pavements, detailed windowed facades, shopfronts, rooftop details, trees and street lamps.
- Named landmarks: Mwangaza Central, City Police Station and Bus Terminal.
- Bus-terminal information kiosk with a first-time interaction.
- First mission framework: **A Place to Sleep**, with an objective tracker, interactive dialogue and local save progression.
- First enterable location: Sunrise Guest House, with a detailed furnished room, framed window opening, curtains, bed, wardrobe, desk, chair, lighting and entrance/exit transitions.
- First named NPC, Daniel, with a detailed procedural uniform, face, clothing details, idle movement and a three-stage conversation.
- On-screen touch buttons for movement, sprint, jump and interaction on touchscreen devices.
- Local save data stored on the device through Godot's `user://` path.
- Offline-first architecture: no network calls, online accounts, remote assets or online dependencies.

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

On touchscreen devices, the prototype displays on-screen movement, sprint, jump and interaction buttons. Drag on the right side of the screen to look around.

## Android and validation status

This is an early prototype, not a finished game or Android release. Android export templates, device testing, proper character art and animation, recorded voice acting, advanced NPC behaviour, vehicles, more enterable buildings, expanded missions and performance profiling remain to be implemented.

A GitHub Actions workflow now attempts a headless Godot import and scene launch on pushes to the development branch. Its result must be checked before treating the project as validated. No physical Android device test has been completed. The current art is custom procedural geometry; it is an improved visual-development pass, not photorealistic final art. Recorded voice performances, a full skeletal animation rig, high-detail original environment assets, expanded NPC behaviour, vehicles, more enterable buildings, expanded missions and Android performance profiling remain outstanding.

## Project principles

- Fully playable offline after installation.
- Scalable graphics and balanced optimisation.
- English dialogue and voice-led storytelling, with optional subtitles.
- Free tools and assets with compatible licences.
- Proprietary source code. All rights reserved.

Copyright © 2026 Jaguar023-dev. All Rights Reserved. No licence is granted to copy, modify, distribute, or commercially exploit this code without the copyright holder's written permission.
