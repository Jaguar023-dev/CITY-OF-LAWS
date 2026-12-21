# CITY OF LAWS

**A WORLD WITHOUT LIMITS. A CITY WITH RULES.**

A proprietary, fully offline, single-player 3D open-world Android game set in the fictional Republic of KENIYAA.

## Current development milestone: first mission prototype

- Godot 4 project using the Compatibility renderer for broad desktop and mobile device support.
- Jaguar third-person controller with walking, sprinting, jumping, camera look and interaction raycast.
- Procedurally assembled greybox streets and city blocks for the first Mwangaza City test area.
- Named landmarks: Mwangaza Central, City Police Station and Bus Terminal.
- Bus-terminal information kiosk with a first-time interaction.
- First mission framework: **A Place to Sleep**, with an objective tracker and dismissible dialogue panel.
- First named NPC, Daniel, with a basic low-poly human-shaped placeholder and a three-stage conversation.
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

The repository changes have not yet been run through the Godot editor or tested on a physical Android device. The current NPC and city geometry are development placeholders, not final realistic assets.

## Project principles

- Fully playable offline after installation.
- Scalable graphics and balanced optimisation.
- English dialogue and voice-led storytelling, with optional subtitles.
- Free tools and assets with compatible licences.
- Proprietary source code. All rights reserved.

Copyright © 2026 Jaguar023-dev. All Rights Reserved. No licence is granted to copy, modify, distribute, or commercially exploit this code without the copyright holder's written permission.
