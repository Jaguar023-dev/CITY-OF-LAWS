#if UNITY_EDITOR
using System.Collections.Generic;
using UMA;
using UMA.CharacterSystem;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class JaguarUmaSetupMenu
{
    public const string LocomotionControllerPath = "Assets/UMA/UMA3/Animation/Locomotion.controller";

    private static readonly string[] RequiredContentPaths =
    {
        "Assets/UMA/UMA3/Races/HumanMale30.asset",
        "Assets/UMA/UMA3/Wearables/Wardrobe/male_tshirt_white_Recipe.asset",
        "Assets/UMA/UMA3/Wearables/Wardrobe/male_sportpants_alt_black_Recipe.asset",
        "Assets/UMA/UMA3/Wearables/Wardrobe/male_shoe_low_white.001_Recipe.asset",
        "Assets/UMA/UMA3/Wearables/Wardrobe/bb_male_haircut_Recipe.asset",
        "Assets/UMA/UMA3/Wearables/HairAndBeards/Beard_Goatee_Recipe.asset",
        LocomotionControllerPath
    };

    [MenuItem("CITY OF LAWS/Characters/Validate UMA 3 Content")]
    public static void ValidateUmaContent()
    {
        bool ready = ValidateRequiredContent(out string report);
        EditorUtility.DisplayDialog(ready ? "UMA 3 content ready" : "UMA 3 setup incomplete", report, "OK");
        if (!ready)
            Debug.LogError(report);
        else
            Debug.Log(report);
    }

    public static bool ValidateRequiredContent(out string report)
    {
        var missing = new List<string>();
        foreach (string path in RequiredContentPaths)
        {
            if (AssetDatabase.LoadAssetAtPath<Object>(path) == null)
                missing.Add(path);
        }

        var indexer = UMAAssetIndexer.Instance;
        if (indexer == null)
            missing.Add("UMA Global Library / Asset Indexer (open UMA > Welcome to UMA and rebuild the library)");

        if (missing.Count > 0)
        {
            report = "The Mwangaza scene is blocked until these UMA 3 assets are installed and indexed:\n\n- " +
                string.Join("\n- ", missing) +
                "\n\nInstall the free UMA 3 Content package, open UMA > Welcome to UMA, install URP support if prompted, and rebuild the UMA Library. Then run this check again.";
            return false;
        }

        var requiredRecipes = new[]
        {
            "male_tshirt_white_Recipe",
            "male_sportpants_alt_black_Recipe",
            "male_shoe_low_white.001_Recipe",
            "bb_male_haircut_Recipe",
            "Beard_Goatee_Recipe"
        };
        var missingRecipes = new List<string>();
        foreach (string recipeName in requiredRecipes)
        {
            if (indexer.GetRecipeWardrobeTextCollection(recipeName) as UMAWardrobeRecipe == null)
                missingRecipes.Add(recipeName);
        }

        if (missingRecipes.Count > 0)
        {
            report = "The UMA files are present but these wardrobe recipes are not indexed:\n\n- " +
                string.Join("\n- ", missingRecipes) +
                "\n\nUse UMA > Welcome to UMA and rebuild the UMA Library, then run this check again.";
            return false;
        }

        report = "UMA 3 content paths, Human Male 3.0 race, all five Jaguar wardrobe recipes, locomotion controller and Global Library are present. The runtime-generated character and animation still require Play Mode verification.";
        return true;
    }

    [MenuItem("CITY OF LAWS/Characters/Create Jaguar (UMA)")]
    private static void CreateJaguar()
    {
        if (!ValidateRequiredContent(out string report))
        {
            EditorUtility.DisplayDialog("UMA 3 content required", report, "OK");
            return;
        }

        var existing = GameObject.Find("Jaguar");
        if (existing != null)
        {
            Selection.activeGameObject = existing;
            Debug.LogWarning("A Jaguar object already exists in this scene. Select it instead of creating a duplicate.");
            return;
        }

        var actor = new GameObject("Jaguar");
        Undo.RegisterCreatedObjectUndo(actor, "Create Jaguar UMA Avatar");
        actor.transform.position = Vector3.zero;
        var avatar = actor.AddComponent<DynamicCharacterAvatar>();
        if (!ConfigureAnimation(avatar))
        {
            Undo.DestroyObjectImmediate(actor);
            EditorUtility.DisplayDialog("UMA locomotion missing", "The UMA locomotion controller could not be assigned. Jaguar was not created.", "OK");
            return;
        }
        actor.AddComponent<JaguarUmaBootstrap>();
        Selection.activeGameObject = actor;
        EditorSceneManager.MarkSceneDirty(actor.scene);
        Debug.Log("Jaguar UMA actor created. Enter Play Mode to verify the generated skinned mesh, Humanoid rig and locomotion controller.");
    }

    public static bool ConfigureAnimation(DynamicCharacterAvatar avatar)
    {
        var controller = AssetDatabase.LoadAssetAtPath<RuntimeAnimatorController>(LocomotionControllerPath);
        if (controller == null)
        {
            Debug.LogError("UMA Locomotion.controller is missing. Install the UMA 3 Content package before creating Jaguar.", avatar);
            return false;
        }

        avatar.raceAnimationControllers.defaultAnimationController = controller;
        avatar.KeepAnimatorController = true;
        EditorUtility.SetDirty(avatar);
        Debug.Log("UMA Locomotion controller assigned to Jaguar.", avatar);
        return true;
    }
}
#endif
