#!/usr/bin/env python3
"""Static validation for the Unity migration and bundled offline GLB assets."""
from pathlib import Path
import json
import struct

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "UnityProject"
MANIFEST = PROJECT / "Packages" / "manifest.json"
VERSION = PROJECT / "ProjectSettings" / "ProjectVersion.txt"
BOOTSTRAP = PROJECT / "Assets" / "Scripts" / "JaguarUmaBootstrap.cs"
EDITOR_MENU = PROJECT / "Assets" / "Editor" / "JaguarUmaSetupMenu.cs"
UMA_READINESS = PROJECT / "Assets" / "Editor" / "UmaContentReadiness.cs"
SCENE_BUILDER = PROJECT / "Assets" / "Editor" / "MwangazaCitySceneBuilder.cs"
PLAYER_CONTROLLER = PROJECT / "Assets" / "Scripts" / "MwangazaThirdPersonController.cs"
FOLLOW_CAMERA = PROJECT / "Assets" / "Scripts" / "ThirdPersonFollowCamera.cs"
NPC_WANDER = PROJECT / "Assets" / "Scripts" / "MwangazaNpcWander.cs"
MINIMAP = PROJECT / "Assets" / "Scripts" / "MwangazaMinimapFollow.cs"
MISSION = PROJECT / "Assets" / "Scripts" / "MwangazaFirstMission.cs"
MISSION_TRIGGER = PROJECT / "Assets" / "Scripts" / "MwangazaGuestHouseTrigger.cs"
WAYPOINT_BEACON = PROJECT / "Assets" / "Scripts" / "MwangazaWaypointBeacon.cs"
TRAFFIC = PROJECT / "Assets" / "Scripts" / "MwangazaTrafficCruise.cs"
SAVE_SYSTEM = PROJECT / "Assets" / "Scripts" / "MwangazaSaveSystem.cs"
RUNTIME_SETTINGS = PROJECT / "Assets" / "Scripts" / "MwangazaRuntimeSettings.cs"
SOURCE_REGISTER = ROOT / "assets" / "external" / "ASSET_SOURCES.md"

def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("FAIL: " + message)

manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
dependencies = manifest["dependencies"]
require("v3.1.7" in dependencies.get("com.umasteeringgroup.uma", ""), "UMA Core must be pinned to v3.1.7")
require(dependencies.get("com.unity.cloud.gltfast") == "6.21.0", "glTFast 6.21.0 dependency missing")
require("6000.3.26f1" in VERSION.read_text(encoding="utf-8"), "Unity editor version mismatch")
require(BOOTSTRAP.is_file() and EDITOR_MENU.is_file() and UMA_READINESS.is_file(), "Jaguar UMA bootstrap, editor menu or content readiness validator missing")
require(SCENE_BUILDER.is_file() and PLAYER_CONTROLLER.is_file() and FOLLOW_CAMERA.is_file() and NPC_WANDER.is_file() and MINIMAP.is_file() and MISSION.is_file() and MISSION_TRIGGER.is_file() and WAYPOINT_BEACON.is_file() and TRAFFIC.is_file() and SAVE_SYSTEM.is_file() and RUNTIME_SETTINGS.is_file(), "Mwangaza scene builder, NPC, minimap, mission, traffic, save, runtime or mobile controller scripts missing")
ANIMATION_SETUP = PROJECT / "Assets" / "Editor" / "JaguarUmaSetupMenu.cs"
require("Locomotion.controller" in ANIMATION_SETUP.read_text(encoding="utf-8"), "UMA locomotion controller assignment missing")
require("ValidateRequiredContent" in ANIMATION_SETUP.read_text(encoding="utf-8"), "UMA setup must block Jaguar creation until content is ready")
require("defaultAnimationController" in ANIMATION_SETUP.read_text(encoding="utf-8"), "UMA default animation controller not configured")
require("Direction" in PLAYER_CONTROLLER.read_text(encoding="utf-8"), "UMA directional locomotion parameter missing")
player_code = PLAYER_CONTROLLER.read_text(encoding="utf-8")
require("sprintFingerId" in player_code and "RUN" in player_code and "MOVE" in player_code, "visible Android movement/sprint controls missing")
require("inSprintZone" in FOLLOW_CAMERA.read_text(encoding="utf-8"), "camera must ignore the sprint touch control")
scene_builder_code = SCENE_BUILDER.read_text(encoding="utf-8")
require("CreatePedestrians()" in scene_builder_code and "BuildPedestrianNavigation()" in scene_builder_code, "Mwangaza pedestrian population or navigation setup missing")
for npc in ["businessman-rigged.glb", "business-woman-rigged.glb", "casual-man-rigged.glb", "casual-woman-rigged.glb", "doctor-rigged.glb", "construction-worker-rigged.glb", "police-officer-rigged.glb", "judge-rigged.glb"]:
    require(npc in scene_builder_code, f"ready-made NPC model not assigned: {npc}")
require("Assets/GameAssets/People/business-man.glb" not in scene_builder_code, "legacy low-poly NPC models must not remain in the scene builder")
require("CreateStreetFurniture()" in scene_builder_code and "CreateTrafficSignal" in scene_builder_code, "Mwangaza street furniture/traffic signals missing")
require("Mwangaza City Police Station" in scene_builder_code and "Mwangaza Bus Terminal Shelter" in scene_builder_code, "Mwangaza civic building assets are not placed in the scene")
require("CreateVegetation" in scene_builder_code and "PlaceTree" in scene_builder_code, "Mwangaza imported vegetation and LOD placement missing")
pause_script = ROOT / "UnityProject/Assets/Scripts/MwangazaPauseMenu.cs"
require(pause_script.exists(), "Android pause menu script missing")
pause_code = pause_script.read_text(encoding="utf-8")
require("SAVE & RESUME" in pause_code and "Time.timeScale" in pause_code and "MwangazaPauseMenu" in scene_builder_code, "pause and local save controls are not wired into the player")
debug_build_script = ROOT / "UnityProject/Assets/Editor/MwangazaAndroidDebugBuild.cs"
require(debug_build_script.exists(), "automated Android debug build entry point missing")
debug_build_code = debug_build_script.read_text(encoding="utf-8")
require("MwangazaCitySceneBuilder.BuildScene()" in debug_build_code and "BuildOptions.Development | BuildOptions.AllowDebugging" in debug_build_code, "debug APK must regenerate Mwangaza scene and include development debugging")
android_workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
require("buildMethod: MwangazaAndroidDebugBuild.BuildDebugApk" in android_workflow, "Android workflow does not call the Mwangaza debug build entry point")
require("CreateHospitalHelipad()" in scene_builder_code and "Mwangaza General Hospital Rooftop Helipad" in scene_builder_code and all(name in scene_builder_code for name in ["Hospital Helipad H - Left Stroke", "Hospital Helipad H - Right Stroke", "Hospital Helipad H - Crossbar"]), "marked hospital rooftop helipad geometry missing")
require("man-base-character-rigged.glb" in scene_builder_code, "ready-made rigged Jaguar asset is not required by the scene builder")
require("Assets/GameAssets/Characters/man-base-character-rigged.glb" in scene_builder_code, "ready-made Jaguar must be staged in the Characters folder")
require("ConfigureJaguarAnimation" in scene_builder_code and "idleState.motion = idle != null ? idle : walk" in scene_builder_code and "runState.motion = run" in scene_builder_code, "ready-made Jaguar Idle/Walk/Run locomotion setup missing")
require("GetPedestrianAssetPaths()" in scene_builder_code and "Mwangaza NPC assets not ready" in scene_builder_code, "all eight ready-made NPCs must pass scene preflight; no silent omissions")
require("Mwangaza NPC animation missing" in scene_builder_code and "GetComponentInChildren<Animator>(true)" in scene_builder_code, "every NPC must have an imported Animator and Walk clip before scene generation")
require("idleState.motion = idle != null ? idle : walk" in scene_builder_code and "if (idle == null) idleState.speed = 0f" in scene_builder_code, "NPCs and Jaguar need a safe static idle pose when source GLBs omit Idle clips")
require("DynamicCharacterAvatar" not in scene_builder_code and "JaguarUmaBootstrap" not in scene_builder_code, "ready-made Jaguar path must not depend on UMA runtime generation")
traffic_code = TRAFFIC.read_text(encoding="utf-8")
require("MwangazaTrafficCruise" in scene_builder_code and "CreateTrafficFleet" in scene_builder_code and "cruise.Configure(eastbound ? 1f : -1f" in scene_builder_code, "Mwangaza offline traffic fleet is not configured")
require("Mathf.Repeat" in traffic_code and "Time.deltaTime" in traffic_code, "offline traffic loop movement missing")
require("CreateMinimap" in scene_builder_code and "RenderTexture" in MINIMAP.read_text(encoding="utf-8"), "Mwangaza offline minimap is missing")
mission_code = MISSION.read_text(encoding="utf-8")
mission_trigger_code = MISSION_TRIGGER.read_text(encoding="utf-8")
require("OBJECTIVE: Find Mwangaza Guest House" in mission_code and "CompleteGuestHouseObjective" in mission_code, "first offline guest-house objective missing")
require("new Vector3(19f, 0f, -29f)" in scene_builder_code, "Jaguar must start beside the Mwangaza bus terminal")
require("MwangazaWaypointBeacon" in scene_builder_code and "SetVisible(false)" in mission_code, "visible guest-house waypoint beacon and completion cleanup missing")
require("You have just arrived in Mwangaza City" in mission_code, "first-mission story introduction missing")
require("CreateFirstMission(jaguar.transform)" in scene_builder_code and "Mwangaza Guest House Arrival Trigger" in scene_builder_code, "first mission is not wired into the Mwangaza scene")
require("CompleteGuestHouseObjective" in mission_trigger_code, "guest-house arrival trigger does not complete the objective")
save_code = SAVE_SYSTEM.read_text(encoding="utf-8")
require("PlayerPrefs.Save()" in save_code and "OnApplicationPause" in save_code and "LoadLocalSave" in save_code, "local offline save/load lifecycle missing")
require("MwangazaSaveSystem" in scene_builder_code, "local save system is not wired into the player")
runtime_code = RUNTIME_SETTINGS.read_text(encoding="utf-8")
require("Application.targetFrameRate = 60" in runtime_code and "Screen.orientation = ScreenOrientation.LandscapeLeft" in runtime_code, "Android landscape/performance runtime defaults missing")
require("ConfigureAndroidPlayerSettings" in scene_builder_code and "com.cityoflaws.mwangaza" in scene_builder_code and "forceInternetPermission = false" in scene_builder_code, "Android offline player build settings missing")
require("MWANGAZA CITY" in MINIMAP.read_text(encoding="utf-8"), "Mwangaza minimap label missing")
require("NavMeshAgent" in NPC_WANDER.read_text(encoding="utf-8"), "offline NPC navigation behaviour missing")
require('surface.layerMask = 1 << 10' in scene_builder_code, "pedestrian NavMesh must be restricted to sidewalk layer")
require('SetLayerRecursively(GameObject.Find("West Sidewalk"), 10)' in scene_builder_code, "sidewalk navigation layer assignment missing")
require('new Vector3(-7.6f, 0f' in scene_builder_code, "pedestrian spawn positions are not aligned to sidewalk surfaces")
require("NavMesh.SamplePosition(agent.transform.position" in scene_builder_code and "agent.Warp(hit.position)" in scene_builder_code, "pedestrians are not snapped onto the baked sidewalk NavMesh")
require("ConfigurePedestrianAnimation" in scene_builder_code and "AnimatorController.CreateAnimatorControllerAtPath" in scene_builder_code, "NPC locomotion controller generation missing")
require("IndexOf(\"idle\"" in scene_builder_code and "IndexOf(\"walk\"" in scene_builder_code, "NPC embedded Idle/Walk clip assignment missing")
camera_code = FOLLOW_CAMERA.read_text(encoding="utf-8")
require("SphereCastNonAlloc" in camera_code and "height = 0.15f" in camera_code, "mobile follow-camera collision/pivot setup missing")
require(SOURCE_REGISTER.is_file(), "asset licence register missing")

bootstrap = BOOTSTRAP.read_text(encoding="utf-8")
require("Human Male 3.0" in bootstrap, "legacy UMA setup documentation/bootstrap missing")
require("GetComponentsInChildren<SkinnedMeshRenderer>" in bootstrap, "legacy UMA Jaguar skinned-mesh verification missing")
require("GetRecipeWardrobeTextCollection" in bootstrap, "Jaguar UMA wardrobe recipe lookup is not using the UMA 3 API")
require("RequiredWardrobe" in bootstrap and "missing.Count > 0" in bootstrap, "Jaguar must fail when any required UMA wardrobe item is missing")
require("animator.avatar.isHuman" in bootstrap and "runtimeAnimatorController == null" in bootstrap, "Jaguar must validate its Humanoid rig and locomotion controller")
readiness = EDITOR_MENU.read_text(encoding="utf-8")
for required_path in ["HumanMale30.asset", "male_tshirt_white_Recipe.asset", "male_sportpants_alt_black_Recipe.asset", "male_shoe_low_white.001_Recipe.asset", "bb_male_haircut_Recipe.asset", "Beard_Goatee_Recipe.asset", "Locomotion.controller"]:
    require(required_path in readiness, f"UMA 3 content readiness check missing {required_path}")
require("ValidateRequiredContent" in readiness and "GetRecipeWardrobeTextCollection" in readiness, "UMA content readiness must verify the indexed Global Library and wardrobe recipes")
require("No primitive fallback" in bootstrap, "legacy UMA no-fallback failure reporting missing")
require("male_tshirt_white_Recipe" in bootstrap and "male_sportpants_alt_black_Recipe" in bootstrap, "Jaguar outfit recipes missing")
require("bb_male_haircut_Recipe" in bootstrap and "Beard_Goatee_Recipe" in bootstrap, "Jaguar hair/beard recipes missing")
require("upperMuscle" in bootstrap and "lowerMuscle" in bootstrap and "shoulderWidth" in bootstrap, "Jaguar athletic body DNA configuration missing")
require("OverlayColorData(6)" in bootstrap and "OverlayColorData(2)" in bootstrap, "Jaguar skin/hair shared-color channels are not configured")

npc_files = [
    "businessman-rigged.glb", "business-woman-rigged.glb",
    "casual-man-rigged.glb", "casual-woman-rigged.glb",
    "doctor-rigged.glb", "construction-worker-rigged.glb",
    "police-officer-rigged.glb", "judge-rigged.glb"
]
for npc in npc_files:
    npc_path = PROJECT / "Assets" / "GameAssets" / "People" / npc
    require(npc_path.is_file(), f"ready-made NPC model missing from staged Unity assets: {npc}")
    raw = npc_path.read_bytes()
    json_length, chunk_type = struct.unpack_from("<I4s", raw, 12)
    require(chunk_type == b"JSON" and 20 + json_length <= len(raw), f"{npc} has invalid glTF JSON")
    gltf = json.loads(raw[20:20 + json_length].decode("utf-8").rstrip("\\x00 "))
    require(bool(gltf.get("skins")), f"{npc} has no humanoid skin")
    clips = [animation.get("name", "").lower() for animation in gltf.get("animations", [])]
    for clip_name in ("walk", "run"):
        require(any(clip_name in name for name in clips), f"{npc} is missing {clip_name.title()} animation")
    # Idle is optional: the Unity builder deliberately freezes the first Walk
    # frame as a static standing pose when a source model has no Idle take.

expected = {"Characters": 2, "People": 8, "Vehicles": 15, "Buildings": 17, "Vegetation": 2, "Aircraft": 2, "Interiors": 4}
for category, minimum in expected.items():
    folder = PROJECT / "Assets" / "GameAssets" / category
    models = sorted(folder.glob("*.glb"))
    require(len(models) >= minimum, f"{category}: expected at least {minimum} GLB files, found {len(models)}")
    for model in models:
        raw = model.read_bytes()
        require(len(raw) >= 20, f"{model.relative_to(ROOT)} is empty/truncated")
        magic, version, declared_length = struct.unpack_from("<4sII", raw, 0)
        require(magic == b"glTF", f"{model.relative_to(ROOT)} has invalid GLB magic")
        require(version == 2, f"{model.relative_to(ROOT)} is not glTF 2.0")
        require(declared_length == len(raw), f"{model.relative_to(ROOT)} GLB length header mismatch")
        if category == "People":
            json_length, chunk_type = struct.unpack_from("<I4s", raw, 12)
            require(chunk_type == b"JSON" and 20 + json_length <= len(raw), f"{model.relative_to(ROOT)} has an invalid glTF JSON chunk")
            gltf = json.loads(raw[20:20 + json_length].decode("utf-8").rstrip("\\x00 "))
            require(bool(gltf.get("skins")), f"{model.relative_to(ROOT)} has no rigged skin")
            animation_names = [animation.get("name", "").lower() for animation in gltf.get("animations", [])]
            require(any("walk" in name for name in animation_names), f"{model.relative_to(ROOT)} has no named Walk animation clip")
            require(any("run" in name for name in animation_names), f"{model.relative_to(ROOT)} has no named Run animation clip")

scene_builder_code = (PROJECT / "Assets" / "Editor" / "MwangazaCitySceneBuilder.cs").read_text(encoding="utf-8")
require("CreateVegetation(required[14], required[15])" in scene_builder_code, "Mwangaza vegetation asset indices are incorrect")
require("LoadAssetAtPath<GameObject>(required[16])" in scene_builder_code, "Jaguar asset index is incorrect")
require("CreateInteriorPortals()" in scene_builder_code and "MwangazaInteriorPortal" in scene_builder_code, "Police/court interior portals are not connected")
for portal_name in ("Police Station", "High Court", "Hospital Ward", "Hospital Consultation"):
    require(('CreatePortalPair("' + portal_name + '"' ) in scene_builder_code, f"{portal_name} interior portal pair is missing")
portal_script = PROJECT / "Assets" / "Scripts" / "MwangazaInteriorPortal.cs"
require(portal_script.is_file() and "OnTriggerEnter" in portal_script.read_text(encoding="utf-8"), "offline interior portal behaviour is missing")
print("PASS: Unity project metadata, correct scene asset references, interior portals, ready-made Jaguar rig/animation configuration, first mission, offline saving, Android settings, traffic, mobile controls, pedestrian navigation, street furniture and offline GLB assets.")
for category in expected:
    count = len(list((PROJECT / "Assets" / "GameAssets" / category).glob("*.glb")))
    print(f"  {category}: {count} valid GLB model(s)")
print("NOTE: This is a project/asset check, not a Unity Editor compile or Android runtime test.")
