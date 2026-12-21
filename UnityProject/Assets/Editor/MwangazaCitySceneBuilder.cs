#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Animations;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.AI;
using Unity.AI.Navigation;

/// <summary>
/// Builds a small asset-backed Mwangaza street for first Unity integration tests.
/// Missing GLB assets cause a clear stop; buildings and vehicles are never replaced
/// by primitive models.
/// </summary>
public static class MwangazaCitySceneBuilder
{
    private const string ScenePath = "Assets/Scenes/MwangazaCity.unity";

    [MenuItem("CITY OF LAWS/World/Build Mwangaza Prototype Street")]
    public static void BuildScene()
    {
        string[] required =
        {
            "Assets/GameAssets/Buildings/modern-office-building.glb",
            "Assets/GameAssets/Buildings/modern-commercial-building.glb",
            "Assets/GameAssets/Buildings/1-kanal-house.glb",
            "Assets/GameAssets/Buildings/police-station-building.glb",
            "Assets/GameAssets/Buildings/bus-station.glb",
            "Assets/GameAssets/Buildings/hospital-building.glb",
            "Assets/GameAssets/Buildings/brick-fire-station.glb",
            "Assets/GameAssets/Buildings/modern-school-building.glb",
            "Assets/GameAssets/Buildings/modern-apartment-building.glb",
            "Assets/GameAssets/Buildings/hotel-building.glb",
            "Assets/GameAssets/Buildings/airport-terminal-building.glb",
            "Assets/GameAssets/Vehicles/realistic-modern-car.glb",
            "Assets/GameAssets/Aircraft/air-ambulance-helicopter.glb",
            "Assets/GameAssets/Aircraft/commercial-passenger-airliner.glb",
            "Assets/GameAssets/Vegetation/savanna-acacia-tree.glb",
            "Assets/GameAssets/Vegetation/low-poly-savanna-acacia-tree.glb",
            "Assets/GameAssets/Characters/man-base-character-rigged.glb",
            "Assets/GameAssets/Buildings/courthouse-building.glb",
            "Assets/GameAssets/Buildings/neoclassical-bank-building.glb",
            "Assets/GameAssets/Buildings/supermarket-with-parking-lot.glb",
            "Assets/GameAssets/Buildings/petrol-pump-station.glb",
            "Assets/GameAssets/Buildings/public-library-building.glb",
            "Assets/GameAssets/Buildings/city-hall-building.glb",
            "Assets/GameAssets/Interiors/police-station-interior.glb",
            "Assets/GameAssets/Interiors/courtroom-interior.glb",
            "Assets/GameAssets/Interiors/hospital-room-interior.glb",
            "Assets/GameAssets/Interiors/doctor-consultation-room.glb"
        };

        foreach (string path in required)
        {
            if (AssetDatabase.LoadAssetAtPath<GameObject>(path) == null)
            {
                EditorUtility.DisplayDialog("Mwangaza assets not ready",
                    "Could not import " + path + ". First run bash tools/unity/stage_assets.sh from the repository root and wait for glTFast to finish importing.", "OK");
                return;
            }
        }
        foreach (string path in GetPedestrianAssetPaths())
        {
            var npcPrefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
            if (npcPrefab == null)
            {
                EditorUtility.DisplayDialog("Mwangaza NPC assets not ready",
                    "Could not import required human NPC model " + path + ". Scene generation stopped; no NPC will be silently omitted.", "OK");
                return;
            }
            var npcAnimator = npcPrefab.GetComponentInChildren<Animator>(true);
            var npcClips = System.Array.FindAll(
                System.Array.ConvertAll(AssetDatabase.LoadAllAssetsAtPath(path), asset => asset as AnimationClip),
                clip => clip != null && !clip.name.StartsWith("__preview__", System.StringComparison.OrdinalIgnoreCase));
            bool hasWalk = System.Array.Exists(npcClips,
                clip => clip.name.IndexOf("walk", System.StringComparison.OrdinalIgnoreCase) >= 0);
            if (npcAnimator == null || !hasWalk)
            {
                EditorUtility.DisplayDialog("Mwangaza NPC animation missing",
                    "Required NPC " + path + " must import with an Animator and embedded Walk clip. Scene generation stopped.", "OK");
                return;
            }
        }

        Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        RenderSettings.ambientLight = new Color(0.48f, 0.51f, 0.56f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(0.62f, 0.68f, 0.74f);
        RenderSettings.fogDensity = 0.0025f;

        CreateDirectionalLight();
        CreateStreetSurface();

        PlaceBuilding(required[0], "Mwangaza Office Tower", new Vector3(-23f, 0f, 42f), 20f);
        PlaceBuilding(required[1], "Mwangaza Commercial Centre", new Vector3(23f, 0f, 42f), 13f);
        PlaceBuilding(required[2], "Mwangaza Guest House", new Vector3(0f, 0f, 65f), 9f);
        PlaceBuilding(required[3], "Mwangaza City Police Station", new Vector3(-24f, 0f, -34f), 12f);
        PlaceBuilding(required[4], "Mwangaza Bus Terminal Shelter", new Vector3(24f, 0f, -34f), 3.2f);
        PlaceBuilding(required[5], "Mwangaza General Hospital", new Vector3(-78f, 0f, 68f), 24f);
        PlaceBuilding(required[6], "Mwangaza Fire and Rescue Station", new Vector3(78f, 0f, 68f), 13f);
        PlaceBuilding(required[7], "Mwangaza National School", new Vector3(-78f, 0f, -58f), 15f);
        PlaceBuilding(required[8], "Mwangaza Apartments", new Vector3(78f, 0f, -58f), 21f);
        PlaceBuilding(required[9], "Mwangaza Grand Hotel", new Vector3(0f, 0f, 112f), 25f);
        PlaceBuilding(required[10], "Mwangaza Regional Airport Terminal", new Vector3(145f, 0f, 145f), 18f);
        PlaceBuilding(required[17], "Mwangaza High Court", new Vector3(0f, 0f, -145f), 18f);
        PlaceBuilding(required[18], "Mwangaza National Bank", new Vector3(-82f, 0f, -145f), 12f);
        PlaceBuilding(required[19], "Mwangaza Central Supermarket", new Vector3(82f, 0f, -145f), 10f);
        PlaceBuilding(required[20], "Mwangaza Fuel Station", new Vector3(0f, 0f, -80f), 7f);
        PlaceBuilding(required[21], "Mwangaza Public Library", new Vector3(-82f, 0f, -80f), 15f);
        PlaceBuilding(required[22], "Mwangaza City Hall", new Vector3(82f, 0f, -80f), 18f);
        PlaceInteriorPreview(required[23], "Mwangaza Police Station Interior Preview", new Vector3(-42f, 0f, -48f), 4.8f);
        PlaceInteriorPreview(required[24], "Mwangaza Courtroom Interior Preview", new Vector3(38f, 0f, -153f), 5.0f);
        PlaceInteriorPreview(required[25], "Mwangaza Hospital Ward Interior Preview", new Vector3(-125f, 0f, 65f), 4.5f);
        PlaceInteriorPreview(required[26], "Mwangaza Doctor Consultation Interior Preview", new Vector3(-125f, 0f, 86f), 4.5f);
        CreateInteriorPortals();
        CreateServiceParkingAreas();
        CreateTrafficFleet(required[11]);
        CreateEmergencyVehicles();
        CreateAirportAndAircraft(required[12], required[13]);
        CreateHospitalHelipad();
        CreateVegetation(required[14], required[15]);
        CreateStreetFurniture();

        GameObject jaguarPrefab = AssetDatabase.LoadAssetAtPath<GameObject>(required[16]);
        if (jaguarPrefab == null)
        {
            EditorUtility.DisplayDialog("Jaguar character missing", "The ready-made rigged character could not be imported: " + required[16], "OK");
            return;
        }
        var jaguar = PrefabUtility.InstantiatePrefab(jaguarPrefab) as GameObject;
        if (jaguar == null) jaguar = Object.Instantiate(jaguarPrefab);
        jaguar.name = "Jaguar";
        jaguar.transform.position = new Vector3(19f, 0f, -29f);
        FitToHeight(jaguar, 1.80f);
        if (!ConfigureJaguarAnimation(jaguar, required[16]))
        {
            Object.DestroyImmediate(jaguar);
            EditorUtility.DisplayDialog("Jaguar animation missing", "The ready-made character must include an Animator, Idle, Walk and Run clips. Scene generation stopped.", "OK");
            return;
        }
        var capsule = jaguar.AddComponent<CharacterController>();
        capsule.height = 1.80f;
        capsule.radius = 0.34f;
        capsule.center = new Vector3(0f, 0.90f, 0f);
        capsule.stepOffset = 0.32f;
        capsule.slopeLimit = 48f;
        jaguar.AddComponent<MwangazaRuntimeSettings>();
        jaguar.AddComponent<MwangazaThirdPersonController>();
        CreateFirstMission(jaguar.transform);

        var cameraTarget = new GameObject("CameraTarget").transform;
        cameraTarget.SetParent(jaguar.transform, false);
        cameraTarget.localPosition = new Vector3(0f, 1.45f, 0f);

        var cameraObject = new GameObject("Main Camera");
        cameraObject.tag = "MainCamera";
        var camera = cameraObject.AddComponent<Camera>();
        camera.fieldOfView = 64f;
        camera.nearClipPlane = 0.08f;
        camera.farClipPlane = 650f;
        cameraObject.AddComponent<AudioListener>();
        var follow = cameraObject.AddComponent<ThirdPersonFollowCamera>();
        follow.target = cameraTarget;
        jaguar.GetComponent<MwangazaThirdPersonController>().SetCamera(cameraObject.transform);
        CreateMinimap(jaguar.transform);

        CreatePedestrians();
        BuildPedestrianNavigation();

        ConfigureAndroidPlayerSettings();
        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };

        Directory.CreateDirectory("Assets/Scenes");
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("Mwangaza prototype street created",
            "The Mwangaza scene now includes ready-made hospital, fire station, school, apartments, hotel and airport terminal GLBs, plus parked air ambulance helicopter and passenger aircraft. Enter Play Mode to verify imported models, scale and visuals.", "OK");
    }



    private static void ConfigureAndroidPlayerSettings()
    {
        PlayerSettings.companyName = "CITY OF LAWS";
        PlayerSettings.productName = "CITY OF LAWS";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.cityoflaws.mwangaza");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.stripEngineCode = true;
        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel26;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevelAuto;
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64 | AndroidArchitecture.ARMv7;
        PlayerSettings.Android.forceInternetPermission = false;
    }

    private static void CreateFirstMission(Transform player)
    {
        var mission = player.gameObject.AddComponent<MwangazaFirstMission>();
        player.gameObject.AddComponent<MwangazaSaveSystem>();
        var waypoint = new GameObject("Guest House Mission Waypoint");
        waypoint.transform.position = new Vector3(0f, 1f, 58f);
        waypoint.AddComponent<MwangazaWaypointBeacon>();
        mission.SetWaypoint(waypoint.transform);

        var arrival = new GameObject("Mwangaza Guest House Arrival Trigger");
        arrival.transform.position = new Vector3(0f, 1f, 59f);
        var trigger = arrival.AddComponent<BoxCollider>();
        trigger.isTrigger = true;
        trigger.size = new Vector3(8f, 3f, 5f);
        var body = arrival.AddComponent<Rigidbody>();
        body.isKinematic = true;
        body.useGravity = false;
        arrival.AddComponent<MwangazaGuestHouseTrigger>();
    }

    private static void CreateMinimap(Transform player)
    {
        var mapObject = new GameObject("Mwangaza Minimap Camera");
        var mapCamera = mapObject.AddComponent<Camera>();
        mapCamera.enabled = true;
        mapCamera.depth = -2f;
        mapCamera.cullingMask = 1 << 0 | 1 << 8 | 1 << 9;
        var minimap = mapObject.AddComponent<MwangazaMinimapFollow>();
        minimap.target = player;
        minimap.mapCamera = mapCamera;
    }

    private static string[] GetPedestrianAssetPaths()
    {
        return new[]
        {
            "Assets/GameAssets/People/businessman-rigged.glb",
            "Assets/GameAssets/People/business-woman-rigged.glb",
            "Assets/GameAssets/People/casual-man-rigged.glb",
            "Assets/GameAssets/People/casual-woman-rigged.glb",
            "Assets/GameAssets/People/doctor-rigged.glb",
            "Assets/GameAssets/People/construction-worker-rigged.glb",
            "Assets/GameAssets/People/police-officer-rigged.glb",
            "Assets/GameAssets/People/judge-rigged.glb"
        };
    }

    private static void CreatePedestrians()
    {
        string[] people = GetPedestrianAssetPaths();
        Vector3[] positions =
        {
            new Vector3(-7.6f, 0f, -16f), new Vector3(7.6f, 0f, -12f),
            new Vector3(-7.6f, 0f, -3f), new Vector3(7.6f, 0f, 3f),
            new Vector3(-7.6f, 0f, 12f), new Vector3(7.6f, 0f, 18f),
            new Vector3(-7.6f, 0f, 30f), new Vector3(7.6f, 0f, 34f)
        };

        for (int i = 0; i < people.Length; i++)
        {
            var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(people[i]);
            if (prefab == null)
            {
                Debug.LogError("Mwangaza pedestrian asset missing: " + people[i] +
                    ". Run the offline asset staging script and wait for glTFast import.");
                continue;
            }

            var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
            if (instance == null)
                instance = Object.Instantiate(prefab);
            instance.name = "Mwangaza Pedestrian " + (i + 1);
            instance.transform.position = positions[i];
            FitToHeight(instance, 1.72f);
            if (!ConfigurePedestrianAnimation(instance, people[i]))
                Debug.LogError("Pedestrian animation setup failed for " + people[i] + ". The source GLB must include Idle and Walk clips.");
            var agent = instance.GetComponent<NavMeshAgent>();
            if (agent == null)
                agent = instance.AddComponent<NavMeshAgent>();
            agent.radius = 0.28f;
            agent.height = 1.72f;
            agent.baseOffset = 0f;
            instance.AddComponent<MwangazaNpcWander>();
        }
    }


    private static bool ConfigureJaguarAnimation(GameObject instance, string sourcePath)
    {
        var animator = instance.GetComponentInChildren<Animator>(true);
        if (animator == null || animator.avatar == null || !animator.avatar.isHuman)
        {
            Debug.LogError("Ready-made Jaguar model must have a valid Humanoid Avatar: " + sourcePath);
            return false;
        }
        var clips = System.Array.FindAll(
            System.Array.ConvertAll(AssetDatabase.LoadAllAssetsAtPath(sourcePath), asset => asset as AnimationClip),
            clip => clip != null && !clip.name.StartsWith("__preview__", System.StringComparison.OrdinalIgnoreCase));
        var idle = System.Array.Find(clips, clip => clip.name.IndexOf("idle", System.StringComparison.OrdinalIgnoreCase) >= 0);
        var walk = System.Array.Find(clips, clip => clip.name.IndexOf("walk", System.StringComparison.OrdinalIgnoreCase) >= 0);
        var run = System.Array.Find(clips, clip => clip.name.IndexOf("run", System.StringComparison.OrdinalIgnoreCase) >= 0);
        if (walk == null || run == null)
        {
            Debug.LogError("Ready-made Jaguar model needs embedded Idle, Walk and Run clips: " + sourcePath);
            return false;
        }
        const string folder = "Assets/Generated/Player";
        if (!AssetDatabase.IsValidFolder("Assets/Generated")) AssetDatabase.CreateFolder("Assets", "Generated");
        if (!AssetDatabase.IsValidFolder(folder)) AssetDatabase.CreateFolder("Assets/Generated", "Player");
        const string path = folder + "/Jaguar_Locomotion.controller";
        if (AssetDatabase.LoadAssetAtPath<AnimatorController>(path) != null) AssetDatabase.DeleteAsset(path);
        var controller = AnimatorController.CreateAnimatorControllerAtPath(path);
        controller.AddParameter("Speed", AnimatorControllerParameterType.Float);
        var machine = controller.layers[0].stateMachine;
        var idleState = machine.AddState("Idle");
        idleState.motion = idle != null ? idle : walk;
        if (idle == null) idleState.speed = 0f; // Hold the first walk-pose frame when the source has no Idle take.
        var walkState = machine.AddState("Walk"); walkState.motion = walk;
        var runState = machine.AddState("Run"); runState.motion = run;
        machine.defaultState = idleState;
        var idleWalk = idleState.AddTransition(walkState); idleWalk.hasExitTime = false; idleWalk.duration = 0.12f;
        idleWalk.AddCondition(AnimatorConditionMode.Greater, 0.15f, "Speed");
        var walkIdle = walkState.AddTransition(idleState); walkIdle.hasExitTime = false; walkIdle.duration = 0.12f;
        walkIdle.AddCondition(AnimatorConditionMode.Less, 0.15f, "Speed");
        var walkRun = walkState.AddTransition(runState); walkRun.hasExitTime = false; walkRun.duration = 0.16f;
        walkRun.AddCondition(AnimatorConditionMode.Greater, 0.82f, "Speed");
        var runWalk = runState.AddTransition(walkState); runWalk.hasExitTime = false; runWalk.duration = 0.16f;
        runWalk.AddCondition(AnimatorConditionMode.Less, 0.82f, "Speed");
        animator.runtimeAnimatorController = controller;
        animator.applyRootMotion = false;
        return true;
    }

    private static bool ConfigurePedestrianAnimation(GameObject instance, string sourcePath)
    {
        var animator = instance.GetComponentInChildren<Animator>(true);
        if (animator == null)
        {
            Debug.LogError("Imported human model has no Animator component: " + sourcePath);
            return false;
        }

        var clips = System.Array.FindAll(
            System.Array.ConvertAll(AssetDatabase.LoadAllAssetsAtPath(sourcePath), asset => asset as AnimationClip),
            clip => clip != null && !clip.name.StartsWith("__preview__", System.StringComparison.OrdinalIgnoreCase));
        var idle = System.Array.Find(clips, clip => clip.name.IndexOf("idle", System.StringComparison.OrdinalIgnoreCase) >= 0);
        var walk = System.Array.Find(clips, clip => clip.name.IndexOf("walk", System.StringComparison.OrdinalIgnoreCase) >= 0);
        if (walk == null)
        {
            Debug.LogError("Expected an embedded Walk animation clip was not found in " + sourcePath);
            return false;
        }

        const string controllerFolder = "Assets/Generated/NPCControllers";
        if (!AssetDatabase.IsValidFolder("Assets/Generated"))
            AssetDatabase.CreateFolder("Assets", "Generated");
        if (!AssetDatabase.IsValidFolder(controllerFolder))
            AssetDatabase.CreateFolder("Assets/Generated", "NPCControllers");

        string safeName = System.IO.Path.GetFileNameWithoutExtension(sourcePath).Replace(" ", "_");
        string controllerPath = controllerFolder + "/" + safeName + "_Locomotion.controller";
        if (AssetDatabase.LoadAssetAtPath<AnimatorController>(controllerPath) != null)
            AssetDatabase.DeleteAsset(controllerPath);
        var controller = AnimatorController.CreateAnimatorControllerAtPath(controllerPath);

        controller.AddParameter("Speed", AnimatorControllerParameterType.Float);
        var stateMachine = controller.layers[0].stateMachine;
        var idleState = stateMachine.AddState("Idle");
        idleState.motion = idle != null ? idle : walk;
        if (idle == null) idleState.speed = 0f; // Static first frame is preferable to a missing controller or T-pose fallback.
        var walkState = stateMachine.AddState("Walk");
        walkState.motion = walk;
        stateMachine.defaultState = idleState;

        var startWalking = idleState.AddTransition(walkState);
        startWalking.hasExitTime = false;
        startWalking.duration = 0.12f;
        startWalking.AddCondition(AnimatorConditionMode.Greater, 0.15f, "Speed");

        var stopWalking = walkState.AddTransition(idleState);
        stopWalking.hasExitTime = false;
        stopWalking.duration = 0.18f;
        stopWalking.AddCondition(AnimatorConditionMode.Less, 0.08f, "Speed");

        animator.runtimeAnimatorController = controller;
        animator.applyRootMotion = false;
        EditorUtility.SetDirty(animator);
        EditorUtility.SetDirty(controller);
        return true;
    }

    private static void BuildPedestrianNavigation()
    {
        var navigation = new GameObject("Mwangaza Pedestrian Navigation");
        var surface = navigation.AddComponent<NavMeshSurface>();
        surface.collectObjects = CollectObjects.All;
        surface.useGeometry = NavMeshCollectGeometry.PhysicsColliders;
        surface.layerMask = 1 << 10; // Sidewalks only; pedestrians cannot path onto the carriageway.
        surface.BuildNavMesh();

        // Agents are created before the surface. Explicitly snap every pedestrian
        // onto the baked sidewalk NavMesh so they do not remain stranded off-mesh.
        foreach (var agent in Object.FindObjectsByType<NavMeshAgent>(FindObjectsSortMode.None))
        {
            if (NavMesh.SamplePosition(agent.transform.position, out NavMeshHit hit, 3f, NavMesh.AllAreas))
            {
                agent.Warp(hit.position);
                agent.enabled = true;
            }
            else
            {
                Debug.LogError("Pedestrian could not be placed on the sidewalk NavMesh: " + agent.name);
            }
        }
    }

    private static void CreateStreetFurniture()
    {
        var lampMaterial = MakeMaterial("Street Lamp Metal", new Color(0.12f, 0.14f, 0.16f));
        var lampHeadMaterial = MakeMaterial("Street Lamp Housing", new Color(0.78f, 0.72f, 0.48f));
        for (int z = -24; z <= 48; z += 12)
        {
            CreateLamp(new Vector3(-9.2f, 0f, z), lampMaterial, lampHeadMaterial);
            CreateLamp(new Vector3(9.2f, 0f, z + 6f), lampMaterial, lampHeadMaterial);
        }

        var lineMaterial = MakeMaterial("Crosswalk White", new Color(0.9f, 0.9f, 0.86f));
        for (int i = -4; i <= 4; i++)
            CreateBlock("Pedestrian Crossing Stripe", new Vector3(i * 1.0f, 0.035f, 13.5f),
                new Vector3(0.62f, 0.025f, 3.8f), lineMaterial);

        var poleMaterial = MakeMaterial("Traffic Signal Pole", new Color(0.10f, 0.12f, 0.13f));
        var redMaterial = MakeMaterial("Traffic Signal Red", new Color(0.72f, 0.06f, 0.035f));
        var amberMaterial = MakeMaterial("Traffic Signal Amber", new Color(0.9f, 0.48f, 0.04f));
        var greenMaterial = MakeMaterial("Traffic Signal Green", new Color(0.08f, 0.55f, 0.18f));
        CreateTrafficSignal(new Vector3(-6.0f, 0f, 13.5f), poleMaterial, redMaterial, amberMaterial, greenMaterial);
        CreateTrafficSignal(new Vector3(6.0f, 0f, 22.5f), poleMaterial, redMaterial, amberMaterial, greenMaterial);
    }

    private static void CreateLamp(Vector3 position, Material metal, Material housing)
    {
        var pole = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        pole.name = "Street Lamp Pole";
        pole.transform.position = position + Vector3.up * 3.0f;
        pole.transform.localScale = new Vector3(0.09f, 3.0f, 0.09f);
        pole.GetComponent<Renderer>().sharedMaterial = metal;

        var arm = GameObject.CreatePrimitive(PrimitiveType.Cube);
        arm.name = "Street Lamp Arm";
        arm.transform.position = position + new Vector3(0.48f, 5.85f, 0f);
        arm.transform.localScale = new Vector3(0.95f, 0.07f, 0.07f);
        arm.GetComponent<Renderer>().sharedMaterial = metal;

        var head = GameObject.CreatePrimitive(PrimitiveType.Cube);
        head.name = "Street Lamp Head";
        head.transform.position = position + new Vector3(0.92f, 5.78f, 0f);
        head.transform.localScale = new Vector3(0.45f, 0.13f, 0.25f);
        head.GetComponent<Renderer>().sharedMaterial = housing;
    }

    private static void CreateTrafficSignal(Vector3 position, Material pole, Material red, Material amber, Material green)
    {
        var post = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        post.name = "Traffic Signal Post";
        post.transform.position = position + Vector3.up * 2.2f;
        post.transform.localScale = new Vector3(0.08f, 2.2f, 0.08f);
        post.GetComponent<Renderer>().sharedMaterial = pole;

        var housing = GameObject.CreatePrimitive(PrimitiveType.Cube);
        housing.name = "Traffic Signal Housing";
        housing.transform.position = position + new Vector3(0f, 4.25f, 0f);
        housing.transform.localScale = new Vector3(0.42f, 1.15f, 0.28f);
        housing.GetComponent<Renderer>().sharedMaterial = pole;
        CreateSignalLens(position + new Vector3(0f, 4.62f, -0.16f), red);
        CreateSignalLens(position + new Vector3(0f, 4.25f, -0.16f), amber);
        CreateSignalLens(position + new Vector3(0f, 3.88f, -0.16f), green);
    }

    private static void CreateSignalLens(Vector3 position, Material material)
    {
        var lens = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        lens.name = "Traffic Signal Lens";
        lens.transform.position = position;
        lens.transform.localScale = Vector3.one * 0.23f;
        lens.GetComponent<Renderer>().sharedMaterial = material;
    }

    private static void SetLayerRecursively(GameObject root, int layer)
    {
        root.layer = layer;
        foreach (Transform child in root.transform)
            SetLayerRecursively(child.gameObject, layer);
    }

    private static void CreateDirectionalLight()
    {
        var lightObject = new GameObject("Mwangaza Sun");
        lightObject.transform.rotation = Quaternion.Euler(48f, -32f, 0f);
        var light = lightObject.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.15f;
        light.shadows = LightShadows.Soft;
    }

    private static void CreateStreetSurface()
    {
        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Mwangaza Ground";
        ground.transform.position = new Vector3(0f, -0.12f, 15f);
        ground.transform.localScale = new Vector3(40f, 1f, 40f);
        ground.GetComponent<Renderer>().sharedMaterial = MakeMaterial("Ground", new Color(0.27f, 0.32f, 0.25f));

        var asphalt = MakeAsphaltMaterial("Mwangaza PBR Asphalt", new Color(0.12f, 0.13f, 0.14f));
        var concrete = MakeMaterial("Pavement Concrete", new Color(0.48f, 0.48f, 0.45f));
        var yellow = MakeMaterial("Road Centreline Paint", new Color(0.93f, 0.72f, 0.18f));
        var white = MakeMaterial("Road Edge and Crossing Paint", new Color(0.92f, 0.92f, 0.86f));

        CreateBlock("Main Boulevard Asphalt", new Vector3(0f, -0.035f, 8f), new Vector3(12f, 0.08f, 300f), asphalt);
        CreateBlock("Cross Street Asphalt", new Vector3(0f, -0.03f, 18f), new Vector3(300f, 0.09f, 12f), asphalt);
        CreateBlock("West Avenue Asphalt", new Vector3(-60f, -0.03f, 8f), new Vector3(10f, 0.08f, 300f), asphalt);
        CreateBlock("East Avenue Asphalt", new Vector3(60f, -0.03f, 8f), new Vector3(10f, 0.08f, 300f), asphalt);
        CreateBlock("South Connector Asphalt", new Vector3(0f, -0.03f, -112f), new Vector3(300f, 0.09f, 10f), asphalt);
        CreateBlock("Eastern Airport Link Avenue", new Vector3(100f, -0.03f, -32f), new Vector3(9f, 0.09f, 300f), asphalt);

        CreateBlock("West Sidewalk", new Vector3(-7.8f, 0.02f, 8f), new Vector3(3.2f, 0.18f, 300f), concrete);
        CreateBlock("East Sidewalk", new Vector3(7.8f, 0.02f, 8f), new Vector3(3.2f, 0.18f, 300f), concrete);
        CreateBlock("North Sidewalk", new Vector3(0f, 0.02f, 27.8f), new Vector3(300f, 0.18f, 3.2f), concrete);
        CreateBlock("South Sidewalk", new Vector3(0f, 0.02f, 8.2f), new Vector3(300f, 0.18f, 3.2f), concrete);

        SetLayerRecursively(GameObject.Find("West Sidewalk"), 10);
        SetLayerRecursively(GameObject.Find("East Sidewalk"), 10);
        SetLayerRecursively(GameObject.Find("North Sidewalk"), 10);
        SetLayerRecursively(GameObject.Find("South Sidewalk"), 10);

        for (int z = -142; z <= 158; z += 12)
        {
            CreateBlock("Broken Yellow Centre Dash", new Vector3(0f, 0.022f, z), new Vector3(0.13f, 0.025f, 4.5f), yellow);
            CreateBlock("West Lane Edge Line", new Vector3(-5.55f, 0.022f, z), new Vector3(0.10f, 0.025f, 4.5f), white);
            CreateBlock("East Lane Edge Line", new Vector3(5.55f, 0.022f, z), new Vector3(0.10f, 0.025f, 4.5f), white);
        }

        // Raised zebra crossing and lane guidance at the main intersection.
        for (float x = -4.5f; x <= 4.5f; x += 1.5f)
            CreateBlock("Pedestrian Zebra Crossing", new Vector3(x, 0.035f, 18f), new Vector3(0.72f, 0.025f, 5.2f), white);

        for (int x = -140; x <= 140; x += 14)
        {
            CreateBlock("Cross Street Centre Dash", new Vector3(x, 0.022f, 18f), new Vector3(5.0f, 0.025f, 0.13f), yellow);
            CreateBlock("South Connector Centre Dash", new Vector3(x, 0.022f, -112f), new Vector3(5.0f, 0.025f, 0.13f), white);
        }
    }

    private static Material MakeAsphaltMaterial(string name, Color baseColor)
    {
        var material = MakeMaterial(name, baseColor);
        var texture = new Texture2D(256, 256, TextureFormat.RGB24, false);
        texture.name = name + " Surface Texture";
        texture.wrapMode = TextureWrapMode.Repeat;
        texture.filterMode = FilterMode.Trilinear;
        var pixels = new Color[256 * 256];
        var random = new System.Random(7319);
        for (int y = 0; y < 256; y++)
        {
            for (int x = 0; x < 256; x++)
            {
                float broad = Mathf.PerlinNoise(x * 0.035f, y * 0.035f);
                float fine = Mathf.PerlinNoise(x * 0.31f + 7.1f, y * 0.31f + 3.8f);
                float grain = (float)(random.NextDouble() - 0.5) * 0.10f;
                float value = Mathf.Clamp(0.70f + broad * 0.18f + fine * 0.10f + grain, 0.48f, 1.0f);
                pixels[y * 256 + x] = new Color(value, value, value, 1f);
            }
        }
        texture.SetPixels(pixels);
        texture.Apply(false, true);
        material.mainTexture = texture;
        material.mainTextureScale = new Vector2(9f, 30f);
        return material;
    }

    private static void CreateVegetation(string realisticTreePath, string distantTreePath)
    {
        // Detailed trees frame parks and the urban edge; light trees create a broad
        // savanna woodland backdrop without burdening the mobile renderer.
        Vector3[] detailed =
        {
            new Vector3(-112f,0f,-145f), new Vector3(-132f,0f,-116f),
            new Vector3(-145f,0f,-72f), new Vector3(-118f,0f,-28f),
            new Vector3(-140f,0f,22f), new Vector3(-116f,0f,76f),
            new Vector3(-145f,0f,126f), new Vector3(-110f,0f,158f),
            new Vector3(112f,0f,-145f), new Vector3(135f,0f,-105f),
            new Vector3(150f,0f,-55f), new Vector3(118f,0f,-8f),
            new Vector3(145f,0f,35f), new Vector3(122f,0f,150f)
        };
        foreach (Vector3 position in detailed)
            PlaceTree(realisticTreePath, "Mwangaza Woodland Acacia", position, 8f);

        // Distant tree belts in irregular clusters; gaps preserve views and access roads.
        Vector3[] clusters =
        {
            new Vector3(-178f,0f,-160f), new Vector3(-160f,0f,-142f), new Vector3(-184f,0f,-112f),
            new Vector3(-174f,0f,-78f), new Vector3(-158f,0f,-52f), new Vector3(-182f,0f,-18f),
            new Vector3(-164f,0f,18f), new Vector3(-186f,0f,54f), new Vector3(-166f,0f,88f),
            new Vector3(-184f,0f,122f), new Vector3(-160f,0f,150f), new Vector3(-185f,0f,176f),
            new Vector3(178f,0f,-160f), new Vector3(160f,0f,-138f), new Vector3(185f,0f,-108f),
            new Vector3(172f,0f,-76f), new Vector3(158f,0f,-48f), new Vector3(183f,0f,-15f),
            new Vector3(165f,0f,20f), new Vector3(187f,0f,55f), new Vector3(166f,0f,90f),
            new Vector3(184f,0f,122f), new Vector3(160f,0f,151f), new Vector3(184f,0f,177f),
            new Vector3(-130f,0f,178f), new Vector3(-88f,0f,184f), new Vector3(-40f,0f,178f),
            new Vector3(10f,0f,184f), new Vector3(55f,0f,178f), new Vector3(95f,0f,184f)
        };
        foreach (Vector3 position in clusters)
            PlaceTree(distantTreePath, "Mwangaza Savanna Tree Belt", position, 7f);
    }

    private static void PlaceTree(string path, string label, Vector3 position, float targetHeight)
    {
        var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
        if (prefab == null)
            throw new System.InvalidOperationException("Required tree asset failed to import: " + path);
        var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
        if (instance == null)
            instance = Object.Instantiate(prefab);
        instance.name = label;
        instance.transform.position = position;
        FitToHeight(instance, targetHeight);
        instance.isStatic = true;
    }

    private static void CreateInteriorPortals()
    {
        CreatePortalPair("Police Station", new Vector3(-24f, 0f, -43f),
            new Vector3(-42f, 0f, -47f), new Vector3(-42f, 0f, -54f),
            new Vector3(-24f, 0f, -40f));
        CreatePortalPair("High Court", new Vector3(0f, 0f, -134f),
            new Vector3(38f, 0f, -151f), new Vector3(38f, 0f, -160f),
            new Vector3(0f, 0f, -130f));
        CreatePortalPair("Hospital Ward", new Vector3(-78f, 0f, 55f),
            new Vector3(-125f, 0f, 64f), new Vector3(-125f, 0f, 72f),
            new Vector3(-78f, 0f, 52f));
        CreatePortalPair("Hospital Consultation", new Vector3(-68f, 0f, 55f),
            new Vector3(-125f, 0f, 85f), new Vector3(-125f, 0f, 93f),
            new Vector3(-68f, 0f, 52f));
    }

    private static void CreatePortalPair(string label, Vector3 entryPosition,
        Vector3 interiorArrival, Vector3 interiorExit, Vector3 streetReturn)
    {
        var arrival = new GameObject(label + " Interior Arrival");
        arrival.transform.position = interiorArrival;
        var exit = new GameObject(label + " Interior Exit");
        exit.transform.position = streetReturn;
        CreatePortalTrigger(label + " Street Entrance", entryPosition, arrival.transform);
        CreatePortalTrigger(label + " Interior Exit Trigger", interiorExit, exit.transform);
    }

    private static void CreatePortalTrigger(string label, Vector3 position, Transform destination)
    {
        var portal = new GameObject(label);
        portal.transform.position = position;
        var collider = portal.AddComponent<BoxCollider>();
        collider.isTrigger = true;
        collider.size = new Vector3(2.2f, 2.8f, 1.4f);
        var body = portal.AddComponent<Rigidbody>();
        body.isKinematic = true;
        body.useGravity = false;
        portal.AddComponent<MwangazaInteriorPortal>().Configure(destination);
    }

    private static void PlaceInteriorPreview(string path, string label, Vector3 position, float targetHeight)
    {
        var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
        if (prefab == null)
            throw new System.InvalidOperationException("Required interior asset failed to import: " + path);
        var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
        if (instance == null) instance = Object.Instantiate(prefab);
        instance.name = label + " - Cutaway Layout";
        instance.transform.position = position;
        FitToHeight(instance, targetHeight);
        instance.isStatic = true;
    }

    private static void CreateServiceParkingAreas()
    {
        var asphalt = MakeAsphaltMaterial("Service Parking Asphalt", new Color(0.13f, 0.14f, 0.15f));
        var white = MakeMaterial("Parking Bay Paint", Color.white);
        Vector3[] centres =
        {
            new Vector3(-78f, -0.015f, 42f),
            new Vector3(78f, -0.015f, 42f),
            new Vector3(-82f, -0.015f, -130f),
            new Vector3(82f, -0.015f, -130f),
            new Vector3(0f, -0.015f, -65f)
        };
        foreach (Vector3 centre in centres)
        {
            CreateBlock("Paved Service Parking Lot", centre, new Vector3(24f, 0.08f, 12f), asphalt);
            for (int i = -4; i <= 4; i++)
                CreateBlock("Painted Parking Bay Divider",
                    centre + new Vector3(i * 2.2f, 0.045f, 0f),
                    new Vector3(0.10f, 0.025f, 5.2f), white);
        }
    }

    private static void PlaceBuilding(string path, string label, Vector3 position, float targetHeight)
    {
        var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
        var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
        if (instance == null)
            instance = Object.Instantiate(prefab);
        instance.name = label;
        SetLayerRecursively(instance, 8); // Exclude building colliders from pedestrian navigation.
        instance.transform.position = position;
        FitToHeight(instance, targetHeight);
        AddBoundsCollider(instance);
    }


    private static void CreateEmergencyVehicles()
    {
        var ambulancePrefab = AssetDatabase.LoadAssetAtPath<GameObject>("Assets/GameAssets/Vehicles/white-ambulance.glb");
        var fireTruckPrefab = AssetDatabase.LoadAssetAtPath<GameObject>("Assets/GameAssets/Vehicles/heavy-rescue-fire-truck.glb");
        if (ambulancePrefab == null || fireTruckPrefab == null)
            throw new System.InvalidOperationException("The CC0 ambulance and fire engine models must be staged before building Mwangaza.");
        var ambulance = PrefabUtility.InstantiatePrefab(ambulancePrefab) as GameObject;
        if (ambulance == null) ambulance = Object.Instantiate(ambulancePrefab);
        ambulance.name = "Mwangaza General Hospital - Ambulance Bay";
        ambulance.transform.position = new Vector3(-68f, 0f, 54f);
        FitToHeight(ambulance, 2.35f);
        SetLayerRecursively(ambulance, 9);
        AddBoundsCollider(ambulance);

        var fireTruck = PrefabUtility.InstantiatePrefab(fireTruckPrefab) as GameObject;
        if (fireTruck == null) fireTruck = Object.Instantiate(fireTruckPrefab);
        fireTruck.name = "Mwangaza Fire and Rescue - Heavy Rescue Engine";
        fireTruck.transform.position = new Vector3(68f, 0f, 54f);
        FitToHeight(fireTruck, 3.25f);
        SetLayerRecursively(fireTruck, 9);
        AddBoundsCollider(fireTruck);
    }

    private static void CreateAirportAndAircraft(string helicopterPath, string airlinerPath)
    {
        // The regional airfield sits beyond the dense civic blocks, with a runway,
        // apron and a direct access road from the eastern edge of the city.
        var runwayMaterial = MakeAsphaltMaterial("Airport Runway PBR Asphalt", new Color(0.10f, 0.11f, 0.12f));
        var apronMaterial = MakeMaterial("Airport Concrete Apron", new Color(0.43f, 0.44f, 0.42f));
        CreateBlock("Mwangaza Regional Airport Runway", new Vector3(110f, -0.025f, 80f), new Vector3(190f, 0.12f, 34f), runwayMaterial);
        CreateBlock("Airport Aircraft Apron", new Vector3(110f, 0.015f, 111f), new Vector3(82f, 0.12f, 34f), apronMaterial);
        CreateBlock("Airport Access Road", new Vector3(80f, -0.02f, 111f), new Vector3(120f, 0.09f, 9f), runwayMaterial);
        CreateBlock("Airport Terminal Access Drive", new Vector3(145f, -0.02f, 128f), new Vector3(9f, 0.09f, 38f), runwayMaterial);
        var runwayMarking = MakeMaterial("Airport Runway Markings", Color.white);
        for (int x = 25; x < 205; x += 14)
            CreateBlock("Runway Centre Dash", new Vector3(x, 0.055f, 80f), new Vector3(7f, 0.025f, 0.42f), runwayMarking);

        var heliPrefab = AssetDatabase.LoadAssetAtPath<GameObject>(helicopterPath);
        var heli = PrefabUtility.InstantiatePrefab(heliPrefab) as GameObject;
        if (heli == null) heli = Object.Instantiate(heliPrefab);
        heli.name = "Mwangaza Air Ambulance Helicopter - Hospital Helipad";
        FitToHeight(heli, 4.2f);
        heli.transform.position = new Vector3(-78f, 24.1f, 68f);

        var planePrefab = AssetDatabase.LoadAssetAtPath<GameObject>(airlinerPath);
        var plane = PrefabUtility.InstantiatePrefab(planePrefab) as GameObject;
        if (plane == null) plane = Object.Instantiate(planePrefab);
        plane.name = "Mwangaza Regional Airport - Parked Passenger Airliner";
        FitToHeight(plane, 8.5f);
        plane.transform.position = new Vector3(110f, 0.1f, 111f);
        plane.transform.rotation = Quaternion.Euler(0f, 90f, 0f);
    }

    private static void CreateHospitalHelipad()
    {
        // Clearly marked rooftop landing pad at the hospital; the bundled air
        // ambulance is positioned over this pad by CreateAirportAndAircraft.
        var pad = MakeMaterial("Hospital Helipad Concrete", new Color(0.34f, 0.36f, 0.37f));
        var marking = MakeMaterial("Hospital Helipad Safety Markings", new Color(0.96f, 0.82f, 0.18f));
        var white = MakeMaterial("Hospital Helipad H Marking", Color.white);
        Vector3 centre = new Vector3(-78f, 23.92f, 68f);
        CreateBlock("Mwangaza General Hospital Rooftop Helipad", centre, new Vector3(18f, 0.22f, 18f), pad);
        float edgeY = 24.055f;
        CreateBlock("Helipad North Safety Edge", centre + new Vector3(0f, 0.13f, 8.1f), new Vector3(16.4f, 0.035f, 0.18f), marking);
        CreateBlock("Helipad South Safety Edge", centre + new Vector3(0f, 0.13f, -8.1f), new Vector3(16.4f, 0.035f, 0.18f), marking);
        CreateBlock("Helipad East Safety Edge", centre + new Vector3(8.1f, 0.13f, 0f), new Vector3(0.18f, 0.035f, 16.4f), marking);
        CreateBlock("Helipad West Safety Edge", centre + new Vector3(-8.1f, 0.13f, 0f), new Vector3(0.18f, 0.035f, 16.4f), marking);
        var letter = new GameObject("Hospital Helipad H");
        letter.transform.position = new Vector3(centre.x, edgeY, centre.z);
        letter.transform.rotation = Quaternion.Euler(90f, 0f, 0f);
        var text = letter.AddComponent<TextMesh>();
        text.text = "H";
        text.anchor = TextAnchor.MiddleCenter;
        text.alignment = TextAlignment.Center;
        text.fontSize = 96;
        text.characterSize = 0.12f;
        text.color = Color.white;
        var renderer = letter.GetComponent<MeshRenderer>();
        renderer.sharedMaterial = white;
    }

    private static void CreateTrafficFleet(string detailedSedanPath)
    {
        string[] paths =
        {
            detailedSedanPath,
            "Assets/GameAssets/Vehicles/box-truck-01.glb",
            "Assets/GameAssets/Vehicles/city-bus-01.glb",
            "Assets/GameAssets/Vehicles/delivery-van-01.glb",
            "Assets/GameAssets/Vehicles/hatchback-01.glb",
            "Assets/GameAssets/Vehicles/pickup-truck-01.glb",
            "Assets/GameAssets/Vehicles/police-car-01.glb",
            "Assets/GameAssets/Vehicles/race-car-01.glb",
            "Assets/GameAssets/Vehicles/rally-car-01.glb",
            "Assets/GameAssets/Vehicles/sedan-01.glb",
            "Assets/GameAssets/Vehicles/sports-car-01.glb",
            "Assets/GameAssets/Vehicles/suv-01.glb",
            "Assets/GameAssets/Vehicles/taxi-01.glb"
        };
        float[] heights = { 1.55f, 3.1f, 3.2f, 2.2f, 1.5f, 1.8f, 1.55f, 1.25f, 1.35f, 1.5f, 1.3f, 1.8f, 1.55f };
        for (int i = 0; i < paths.Length; i++)
        {
            var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(paths[i]);
            if (prefab == null)
                throw new System.InvalidOperationException("Required ready-made traffic model failed to import: " + paths[i]);
            var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
            if (instance == null) instance = Object.Instantiate(prefab);
            bool eastbound = (i % 2) == 0;
            instance.name = "Mwangaza Traffic - " + System.IO.Path.GetFileNameWithoutExtension(paths[i]);
            SetLayerRecursively(instance, 9);
            instance.transform.position = new Vector3(eastbound ? -2.65f : 2.65f, 0f, -120f + i * 19f);
            FitToHeight(instance, heights[i]);
            AddBoundsCollider(instance);
            var cruise = instance.AddComponent<MwangazaTrafficCruise>();
            cruise.Configure(eastbound ? 1f : -1f, eastbound ? 6.2f : 6.0f, -145f, 158f);
        }
    }

    private static void FitToHeight(GameObject root, float targetHeight)
    {
        Bounds bounds = CalculateBounds(root);
        if (bounds.size.y <= 0.001f)
            return;
        root.transform.localScale *= targetHeight / bounds.size.y;
        bounds = CalculateBounds(root);
        root.transform.position += Vector3.up * (root.transform.position.y - bounds.min.y);
    }

    private static Bounds CalculateBounds(GameObject root)
    {
        var renderers = root.GetComponentsInChildren<Renderer>(true);
        if (renderers.Length == 0)
            return new Bounds(root.transform.position, Vector3.one);
        Bounds bounds = renderers[0].bounds;
        for (int i = 1; i < renderers.Length; i++)
            bounds.Encapsulate(renderers[i].bounds);
        return bounds;
    }

    private static void AddBoundsCollider(GameObject root)
    {
        if (root.GetComponentInChildren<Collider>(true) != null)
            return;
        Bounds bounds = CalculateBounds(root);
        var collider = root.AddComponent<BoxCollider>();
        collider.center = root.transform.InverseTransformPoint(bounds.center);
        Vector3 scale = root.transform.lossyScale;
        collider.size = new Vector3(
            bounds.size.x / Mathf.Max(0.001f, scale.x),
            bounds.size.y / Mathf.Max(0.001f, scale.y),
            bounds.size.z / Mathf.Max(0.001f, scale.z));
    }

    private static void CreateBlock(string name, Vector3 position, Vector3 size, Color color)
    {
        CreateBlock(name, position, size, MakeMaterial(name + " Material", color));
    }

    private static void CreateBlock(string name, Vector3 position, Vector3 size, Material material)
    {
        var block = GameObject.CreatePrimitive(PrimitiveType.Cube);
        block.name = name;
        block.transform.position = position;
        block.transform.localScale = size;
        block.GetComponent<Renderer>().sharedMaterial = material;
    }

    private static Material MakeMaterial(string name, Color color)
    {
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null)
            shader = Shader.Find("Standard");
        var material = new Material(shader) { name = name, color = color };
        return material;
    }
}
#endif
