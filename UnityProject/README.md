# CITY OF LAWS — Unity migration

This is a parallel Unity 6.3 project. The existing Godot project remains intact on the `Repo` branch while the Unity migration is evaluated on `unity-migration`.

## Why Unity

The MPFB2 build path was abandoned after repeated pipeline failures. The final attempt successfully downloaded Blender, MPFB2 and the 267 MB CC0 MakeHuman system asset archive, but the character generator stopped because the script requested `eyes/brown.mhclo`, which is absent from that archive. The generator did not produce a Jaguar model.

UMA is the chosen character system: the official UMA repository describes UMA 3 as an open-source runtime humanoid creation/customisation system, with current support for Unity 6.3+. UMA Core is MIT-licensed; editable character content is installed separately through its in-editor Welcome workflow. See https://github.com/umasteeringgroup/UMA.

## Editor setup

1. Install Unity **6.3 LTS** (project version `6000.3.26f1`) with Android Build Support, Android SDK & NDK Tools, and OpenJDK.
2. Open this `UnityProject` folder in Unity Hub.
3. Allow Package Manager to resolve UMA Core, URP, Input System, AI Navigation and glTFast.
4. In Unity, use **UMA > Welcome to UMA** to install the matching URP support and UMA 3 Content. Do not install UMA Core twice; it is already a UPM dependency.
5. From the repository root, run `bash tools/unity/stage_assets.sh`. The script copies the already-licensed GLB models and textures from the canonical offline asset folders into `UnityProject/Assets/GameAssets` for glTFast editor import. Wait for Unity to finish importing them.
6. Use **CITY OF LAWS > Characters > Validate UMA 3 Content** to check that the actual race, all five Jaguar wardrobe recipes, locomotion controller and indexed Global Library are present. UMA 3 remains in the project as an optional character-authoring tool, but the playable scene no longer depends on UMA content. The first mission uses a ready-made CC0 rigged male GLB with embedded Walk and Run takes as Jaguar, and generates an Animator Controller with a bind-pose idle state. The downloaded model is staged into `Assets/GameAssets/Characters`. Then use **CITY OF LAWS > World > Build Mwangaza Prototype Street** to create `Assets/Scenes/MwangazaCity.unity` from the imported office, commercial, guest-house, police-station and bus-shelter GLBs, plus savanna acacias and the detailed car. The near-field trees use the detailed CC0 model; distant trees use a 215-triangle Kenney CC0 LOD model. This is still an integration street, not the finished city.
7. On Android, a visible virtual movement pad appears at bottom-left, hold RUN at bottom-right to sprint, and drag the remaining right-side area to orbit the follow camera. Keyboard/gamepad movement and right-mouse camera orbit work in the Editor. These controls use Unity's Input System package.
8. Pedestrian navigation is restricted to the sidewalk layer: the generated NavMesh excludes the road carriageway, and the eight NPC spawn points are placed on the pavements. After baking, the builder explicitly samples and warps every pedestrian onto the sidewalk NavMesh, reporting an error if a spawn cannot be placed. This keeps wandering pedestrians off the main traffic lanes and avoids agents starting off the navigation mesh.

The prototype street now places four instances of the imported CC0 detailed sedan on two lanes, moving in opposite directions with deterministic offline loop paths. This is a simple traffic pass, not yet a full traffic-light, junction, collision-avoidance or driving simulation.

The scene builder configures the Android application identifier, landscape orientation, IL2CPP backend, ARMv7/ARM64 targets, minimum Android API 26, and disables Unity's forced Internet permission. A runtime component targets 60 FPS and keeps the display awake while playing. Actual APK generation still requires a Unity Editor build environment and Android toolchain; these settings alone do not produce an APK.

Jaguar's position, heading and first-objective completion are saved locally on the device every 12 seconds and when Android pauses or closes the app. Progress uses Unity PlayerPrefs only; there is no login, cloud save or network requirement. This is an initial single-slot save and has not yet been tested on an Android device.

The first playable objective is now wired into the scene: Jaguar arrives in Mwangaza with the task of finding the guest house. A waypoint direction and distance are shown on the mobile HUD, and entering the guest-house arrival area completes the objective. This is a basic gameplay objective; the planned voiced cinematic introduction and voice acting are not implemented yet.

The first playable Jaguar now uses a ready-made CC0 rigged human model rather than UMA runtime generation. The model is a neutral adult male in a T-shirt and shorts, with a humanoid skeleton and Walk/Run animation takes; it is not yet a custom African character sculpt. The scene builder requires the model, verifies its Humanoid Avatar and embedded clips, and stops rather than substituting a primitive. UMA 3 remains available as an optional future character-customisation system. Runtime animation playback and appearance still need a Unity Editor/Android visual test.

## Cloud Android APK build

A manual GitHub Actions workflow is prepared at `.github/workflows/android-apk.yml`. It builds an installable APK with GameCI and uploads it as the `CITY-OF-LAWS-Android-APK` artifact. It will safely skip the Unity build if the required secrets are absent.

Before the first build, a Unity Personal license must be activated in Unity Hub on a computer. In the private repository, open **Settings → Secrets and variables → Actions** and add these repository secrets:
- `UNITY_LICENSE`: the contents of the activated `.ulf` license file.
- `UNITY_EMAIL`: the Unity account email.
- `UNITY_PASSWORD`: the Unity account password.

Never put these credentials in commits, issues, or chat. Then open **Actions → Build Android APK → Run workflow**. If successful, open the completed run and download the `CITY-OF-LAWS-Android-APK` artifact. GameCI's current instructions require the Personal license file and account credentials for CI activation: https://game.ci/docs/github/activation/ and https://game.ci/docs/github/builder/.

Because the developer currently has no laptop, the one-time Unity Hub license activation is still a blocker. The workflow is prepared, but no APK has been built or tested yet.

## Non-negotiable project rules

- Android, single-player and fully offline at runtime.
- No paid tools, subscriptions, online APIs, cloud saves or remote asset downloads.
- All bundled assets must have a recorded licence and attribution where required.
- Do not replace Jaguar with primitive geometry. The UMA-generated human must have a proper body, face, skin, clothing, skeleton and compatible animations before it is accepted.
- Preserve Mwangaza City as the only playable development area until it is tested and polished.
- The Godot project is retained as a fallback until Unity reaches a verified playable milestone.

## Current migration status

The Unity project structure and offline asset files pass the dedicated GitHub Actions validation. The private branch stages a ready-made Jaguar GLB, 8 rigged human GLBs, 15 vehicle GLBs, 17 building GLBs, 4 interior GLBs, 2 aircraft GLBs and 2 savanna tree GLBs; the validator checks their glTF 2.0 binary headers. The editor scene builder now places all eight imported human NPC models, adds sidewalk roaming with an offline NavMesh, generates per-character Idle/Walk Animator Controllers from the GLBs' embedded clips (freezing the first Walk frame only when an Idle take is absent), and builds street lamps, traffic signals and a marked pedestrian crossing, and renders a player-centred rotating top-down minimap without any online dependency. Touch movement and follow-camera scripts are committed. The CI validator also checks that every NPC GLB contains a skin and embedded animation clips. The UMA setup checker now explicitly requires the Human Male 3.0 race asset, five exact wardrobe recipes, the UMA3 locomotion controller and a working UMA Global Library. However, Unity Editor package resolution, C# compilation, UMA content installation, generated Jaguar appearance, imported NPC animation playback, visual scene inspection and Android device testing have **not** yet been verified. No successful Unity build is claimed.
