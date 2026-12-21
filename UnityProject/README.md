# CITY OF LAWS — Unity migration

This is a parallel Unity 6.3 project. The existing Godot project remains intact on the `Repo` branch while the Unity migration is evaluated on `unity-migration`.

## Why Unity

The MPFB2 build path was abandoned after repeated pipeline failures. The final attempt successfully downloaded Blender, MPFB2 and the 267 MB CC0 MakeHuman system asset archive, but the character generator stopped because the script requested `eyes/brown.mhclo`, which is absent from that archive. The generator did not produce a Jaguar model.

UMA is the chosen character system: the official UMA repository describes UMA 3 as an open-source runtime humanoid creation/customisation system, with current support for Unity 6.3+. UMA Core is MIT-licensed; character content is installed separately through its in-editor Welcome workflow. See https://github.com/umasteeringgroup/UMA.

## Editor setup

1. Install Unity **6.3 LTS** (project version `6000.3.26f1`) with Android Build Support, Android SDK & NDK Tools, and OpenJDK.
2. Open this `UnityProject` folder in Unity Hub.
3. Allow Package Manager to resolve UMA Core, URP, Input System, AI Navigation and glTFast.
4. In Unity, use **UMA > Welcome to UMA** to install the matching URP support and UMA 3 Content. Do not install UMA Core twice; it is already a UPM dependency.
5. Use **CITY OF LAWS > World > Build Mwangaza Prototype Street** to create `Assets/Scenes/MwangazaCity.unity` from the imported office, commercial building, guest-house and detailed car GLBs. This is an asset-integration test street, not the finished city.\n6. The left half of the screen is the touch movement area; drag on the right half to orbit the follow camera. Keyboard movement and right-mouse camera orbit work in the Editor.\n7. In the active Unity scene, use **CITY OF LAWS > Characters > Create Jaguar (UMA)** if you want to test Jaguar separately. The bootstrap requires the `Human Male 3.0` race, applies a dark skin tint, requests UMA generation, and checks that a bone-weighted skinned mesh was actually produced. It deliberately reports a hard failure instead of creating a primitive fallback. The Humanoid Animator and animation controller are checked separately and are not yet claimed complete.\n8. From the repository root, run `bash tools/unity/stage_assets.sh`. The script copies the already-licensed, locally stored GLB models and their textures into `UnityProject/Assets/GameAssets` for glTFast editor import.

## Non-negotiable project rules

- Android, single-player and fully offline at runtime.
- No paid tools, subscriptions, online APIs, cloud saves or remote asset downloads.
- All bundled assets must have a recorded licence and attribution where required.
- Do not replace Jaguar with primitive geometry. The UMA-generated human must have a proper body, face, skin, clothing, skeleton and compatible animations before it is accepted.
- Preserve Mwangaza City as the only playable development area until it is tested and polished.
- The Godot project is retained as a fallback until Unity reaches a verified playable milestone.

## Current migration status

This is the project foundation only. UMA Core 3.1.7 is pinned as a package dependency; the editable UMA 3 content, Jaguar recipe, animations, Unity scene and Android build have **not** yet been verified. The upstream 3.1.7 release was published 6 December 2026. Its Core package and content are separate; use the UMA Welcome workflow to install matching URP support and UMA 3 Content. No successful Unity build is claimed.
