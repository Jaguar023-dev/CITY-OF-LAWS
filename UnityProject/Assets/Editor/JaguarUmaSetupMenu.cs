#if UNITY_EDITOR
using UMA.CharacterSystem;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class JaguarUmaSetupMenu
{
    private const string LocomotionControllerPath = "Assets/UMA/UMA3/Animation/Locomotion.controller";

    [MenuItem("CITY OF LAWS/Characters/Create Jaguar (UMA)")]
    private static void CreateJaguar()
    {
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
        ConfigureAnimation(avatar);
        actor.AddComponent<JaguarUmaBootstrap>();
        Selection.activeGameObject = actor;
        EditorSceneManager.MarkSceneDirty(actor.scene);
        Debug.Log("Jaguar UMA actor created. Install UMA 3 Content and build the Global Library before entering Play mode.");
    }

    public static bool ConfigureAnimation(DynamicCharacterAvatar avatar)
    {
        var controller = AssetDatabase.LoadAssetAtPath<RuntimeAnimatorController>(LocomotionControllerPath);
        if (controller == null)
        {
            Debug.LogWarning("UMA Locomotion.controller is not imported yet. Install UMA 3 Content; Jaguar will be generated without a claimed animation controller.", avatar);
            return false;
        }

        avatar.raceAnimationControllers.defaultAnimationController = controller;
        avatar.KeepAnimatorController = true;
        EditorUtility.SetDirty(avatar);
        Debug.Log("UMA Locomotion controller assigned to Jaguar (Idle/Run with directional blending).", avatar);
        return true;
    }
}
#endif
