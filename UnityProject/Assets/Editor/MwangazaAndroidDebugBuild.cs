#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

/// <summary>
/// GameCI entry point for a Development APK. Rebuilds Mwangaza from the
/// checked-in offline assets, then builds only that scene with debug symbols.
/// </summary>
public static class MwangazaAndroidDebugBuild
{
    private const string ScenePath = "Assets/Scenes/MwangazaCity.unity";

    public static void BuildDebugApk()
    {
        if (EditorUserBuildSettings.activeBuildTarget != BuildTarget.Android)
            EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Android, BuildTarget.Android);

        if (AssetDatabase.LoadAssetAtPath<SceneAsset>(ScenePath) != null)
            AssetDatabase.DeleteAsset(ScenePath);

        MwangazaCitySceneBuilder.BuildScene();
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();

        if (AssetDatabase.LoadAssetAtPath<SceneAsset>(ScenePath) == null)
            throw new System.InvalidOperationException(
                "Mwangaza scene generation did not produce " + ScenePath +
                ". Check the preceding Unity Editor log for missing or invalid GLB assets.");

        Directory.CreateDirectory("build/Android");
        var options = new BuildPlayerOptions
        {
            scenes = new[] { ScenePath },
            locationPathName = "build/Android/CITY-OF-LAWS-debug.apk",
            target = BuildTarget.Android,
            options = BuildOptions.Development | BuildOptions.AllowDebugging
        };

        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
            throw new System.InvalidOperationException(
                "Android debug APK build failed: " + report.summary.result +
                " (" + report.summary.totalErrors + " errors).");

        Debug.Log("CITY OF LAWS Android debug APK built: " +
            report.summary.totalSize + " bytes at build/Android/CITY-OF-LAWS-debug.apk");
    }
}
#endif
