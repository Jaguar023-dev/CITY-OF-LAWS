# Unity migration acceptance checklist

- [x] Unity 6.3 project foundation and pinned UMA Core 3.1.7 dependency committed.
- [x] Jaguar UMA bootstrap requests the `Human Male 3.0` race and refuses primitive fallback.
- [x] Character verification checks for a weighted SkinnedMeshRenderer with bones.
- [x] Initial Mwangaza asset-integration street builder and Android touch movement/camera scripts committed.\n- [x] Add eight imported human NPCs, offline NavMesh roaming, street lamps, traffic signals and pedestrian crossing.\n- [x] Generate Idle/Walk Animator Controllers from each imported pedestrian GLB during scene construction.
- [x] Add an offline top-down minimap that follows Jaguar and rotates with his heading.
- [ ] Verify NPC GLB skins and animation clips in CI, then test their playback in Unity.
- [x] Eight CC BY 4.0 human GLBs and the existing vehicle/building GLBs are staged locally.
- [x] Additional CC0 office/commercial buildings and detailed car pass GLB file validation in CI.
- [ ] Unity Editor package resolution and compilation.
- [ ] Import UMA 3 content and build the UMA Global Library.
- [ ] Generate Jaguar and visually inspect skin, face, body proportions, clothing and rig.
- [x] Configure UMA's included Idle/Run directional locomotion controller and drive Speed/Direction parameters in code.
- [ ] Verify the locomotion clips visually in Unity and add/test facial expressions.
- [ ] Build and test on a physical Android device.

A checked static/asset item is not a substitute for the uncompleted Unity Editor, visual or Android tests.
