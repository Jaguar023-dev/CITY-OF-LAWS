#if UNITY_EDITOR
using System.IO;
using UMA.CharacterSystem;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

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
            "Assets/GameAssets/Vehicles/realistic-modern-car.glb"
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
        PlaceVehicle(required[3], new Vector3(0f, 0f, -11f));

        var jaguar = new GameObject("Jaguar");
        jaguar.transform.position = new Vector3(0f, 0f, -3.5f);
        var umaAvatar = jaguar.AddComponent<DynamicCharacterAvatar>();
        JaguarUmaSetupMenu.ConfigureAnimation(umaAvatar);
        jaguar.AddComponent<JaguarUmaBootstrap>();
        var capsule = jaguar.AddComponent<CharacterController>();
        capsule.height = 1.82f;
        capsule.radius = 0.34f;
        capsule.center = new Vector3(0f, 0.91f, 0f);
        capsule.stepOffset = 0.32f;
        capsule.slopeLimit = 48f;
        jaguar.AddComponent<MwangazaThirdPersonController>();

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

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };

        Directory.CreateDirectory("Assets/Scenes");
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("Mwangaza prototype street created",
            "The scene uses three imported building models, one detailed CC0 vehicle, and an UMA Jaguar actor. Install UMA 3 Content and build the Global Library before Play. Jaguar will report a clear failure if its rigged human mesh is not generated.", "OK");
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
        ground.transform.position = new Vector3(0f, -0.12f, 10f);
        ground.transform.localScale = new Vector3(12f, 1f, 12f);
        ground.GetComponent<Renderer>().sharedMaterial = MakeMaterial("Ground", new Color(0.27f, 0.32f, 0.25f));

        CreateBlock("Main Road", new Vector3(0f, -0.035f, 8f), new Vector3(11f, 0.08f, 110f), new Color(0.13f, 0.14f, 0.15f));
        CreateBlock("Cross Street", new Vector3(0f, -0.03f, 18f), new Vector3(110f, 0.09f, 10f), new Color(0.13f, 0.14f, 0.15f));
        CreateBlock("West Sidewalk", new Vector3(-7.2f, 0.02f, 8f), new Vector3(2.8f, 0.18f, 110f), new Color(0.48f, 0.48f, 0.44f));
        CreateBlock("East Sidewalk", new Vector3(7.2f, 0.02f, 8f), new Vector3(2.8f, 0.18f, 110f), new Color(0.48f, 0.48f, 0.44f));
        CreateBlock("North Sidewalk", new Vector3(0f, 0.02f, 25.2f), new Vector3(110f, 0.18f, 2.8f), new Color(0.48f, 0.48f, 0.44f));
        CreateBlock("South Sidewalk", new Vector3(0f, 0.02f, 0.8f), new Vector3(110f, 0.18f, 2.8f), new Color(0.48f, 0.48f, 0.44f));

        var markingMaterial = MakeMaterial("Road Markings", new Color(0.88f, 0.84f, 0.62f));
        for (int z = -42; z <= 58; z += 8)
            CreateBlock("Centre Lane Marking", new Vector3(0f, 0.02f, z), new Vector3(0.16f, 0.025f, 3.2f), markingMaterial);
    }

    private static void PlaceBuilding(string path, string label, Vector3 position, float targetHeight)
    {
        var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
        var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
        if (instance == null)
            instance = Object.Instantiate(prefab);
        instance.name = label;
        instance.transform.position = position;
        FitToHeight(instance, targetHeight);
        AddBoundsCollider(instance);
    }

    private static void PlaceVehicle(string path, Vector3 position)
    {
        var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
        var instance = PrefabUtility.InstantiatePrefab(prefab) as GameObject;
        if (instance == null)
            instance = Object.Instantiate(prefab);
        instance.name = "Mwangaza Traffic - Detailed Sedan";
        instance.transform.position = position;
        FitToHeight(instance, 1.65f);
        AddBoundsCollider(instance);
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
