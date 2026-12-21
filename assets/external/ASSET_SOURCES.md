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

## Integration policy

- External models are downloaded during the offline-development build pipeline and committed into the private repository so the finished Android game does not need internet access.
- Never download assets at game runtime.
- Keep each asset's licence and credit information with the project.
- Inspect imported scale, materials, orientation, skeleton and animation clips before broad deployment.
- Optimise mesh complexity, texture sizes, collision shapes and LODs for Android.
