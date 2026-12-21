#if UNITY_EDITOR
using UMA.CharacterSystem;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class JaguarUmaSetupMenu
{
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
        actor.AddComponent<DynamicCharacterAvatar>();
        actor.AddComponent<JaguarUmaBootstrap>();
        Selection.activeGameObject = actor;
        EditorSceneManager.MarkSceneDirty(actor.scene);
        Debug.Log("Jaguar UMA actor created. Install UMA 3 Content and build the Global Library before entering Play mode.");
    }
}
#endif
