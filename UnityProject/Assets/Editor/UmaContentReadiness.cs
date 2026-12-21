#if UNITY_EDITOR
using UnityEditor;
using UnityEngine;

/// <summary>
/// Small discoverable editor entry point for checking the actual UMA 3 content
/// install and indexed Global Library before building Mwangaza.
/// </summary>
public static class UmaContentReadiness
{
    [MenuItem("CITY OF LAWS/Characters/Open UMA Welcome")]
    public static void OpenUmaWelcome()
    {
        if (!EditorApplication.ExecuteMenuItem("UMA/Welcome to UMA"))
        {
            EditorUtility.DisplayDialog(
                "UMA Welcome window unavailable",
                "UMA Core is not fully loaded. Wait for Unity Package Manager and script compilation, then open UMA > Welcome to UMA from the main menu.",
                "OK");
        }
    }
}
#endif
