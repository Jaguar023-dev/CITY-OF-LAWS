# CITY OF LAWS — MPFB character pipeline

- MPFB2 human generator: https://github.com/makehumancommunity/mpfb2
  - Used as a build-time Blender extension; its GPLv3 code is downloaded in CI and is not copied into the proprietary game source.
- MakeHuman system assets pack: https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html
  - The system asset pack identifies its included system assets as CC0. The generated Jaguar uses the young African male skin, brown eyes, hair, teeth, brows, lashes and clothing from this pack.
- AccuRIG: https://www.reallusion.com/auto-rig/accurig/
  - Free optional desktop auto-rigging fallback. Exports FBX/USD and is not part of automated Linux CI.
- Mixamo: https://www.mixamo.com/
  - Free Adobe-ID service for humanoid rigging and animation. Mixamo-compatible rig is selected for Jaguar. Animation clips must be downloaded and imported into the project; they are not fetched at game runtime.

The first MPFB-generated character is built as assets/characters/jaguar-mpfb.glb, separately from the current live character. It is promoted into gameplay only after Godot verifies a real skeleton and mesh and an Android runtime test passes. All downloaded build inputs are localised in the build process; the shipped game has no runtime internet dependency.
