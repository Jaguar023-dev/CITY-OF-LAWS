using System.Collections;
using UnityEngine;
using UMA;
using UMA.CharacterSystem;

/// <summary>
/// Builds Jaguar from the installed UMA human race. This deliberately fails visibly
/// when UMA content is missing; it never substitutes primitive geometry.
/// </summary>
[DisallowMultipleComponent]
[RequireComponent(typeof(DynamicCharacterAvatar))]
public sealed class JaguarUmaBootstrap : MonoBehaviour
{
    [Header("UMA character")]
    [SerializeField] private string raceName = "Human Male 3.0";
    [SerializeField] private string skinSharedColor = "Skin";
    [SerializeField] private Color skinTint = new Color(0.30f, 0.135f, 0.075f, 1f);
    [SerializeField, Min(1f)] private float generationTimeoutSeconds = 60f;

    private void Start()
    {
        var avatar = GetComponent<DynamicCharacterAvatar>();
        if (UMAAssetIndexer.Instance == null)
        {
            Fail("UMA Global Library is not initialised. Install UMA 3 Content and build the Global Library.");
            return;
        }

        try
        {
            if (!avatar.ChangeRace(raceName))
            {
                Fail($"UMA could not select race '{raceName}'. Check that Human Male 3.0 content is installed and indexed.");
                return;
            }

            var skin = new OverlayColorData(1)
            {
                name = skinSharedColor,
                color = skinTint,
                add = Color.black
            };
            avatar.SetRawColor(skinSharedColor, skin, false);
            avatar.BuildCharacter();
            StartCoroutine(VerifyGeneratedHuman(avatar));
        }
        catch (System.Exception exception)
        {
            Fail($"UMA generation could not start: {exception}");
        }
    }

    private IEnumerator VerifyGeneratedHuman(DynamicCharacterAvatar avatar)
    {
        float elapsed = 0f;
        SkinnedMeshRenderer[] renderers = avatar.GetComponentsInChildren<SkinnedMeshRenderer>(true);
        while (renderers.Length == 0 && elapsed < generationTimeoutSeconds)
        {
            elapsed += Time.unscaledDeltaTime;
            renderers = avatar.GetComponentsInChildren<SkinnedMeshRenderer>(true);
            yield return null;
        }

        bool validSkinnedMesh = false;
        foreach (var renderer in renderers)
        {
            if (renderer != null && renderer.sharedMesh != null &&
                renderer.bones != null && renderer.bones.Length > 0)
            {
                validSkinnedMesh = true;
                break;
            }
        }

        if (!validSkinnedMesh)
        {
            Fail("UMA did not produce a rigged human mesh before the timeout. Check race content, Global Library and generator setup. No primitive fallback was created.");
            yield break;
        }

        var animator = avatar.GetComponentInChildren<Animator>(true);
        if (animator == null || animator.avatar == null)
        {
            Debug.LogWarning("Jaguar has a skinned UMA mesh, but its Humanoid Animator/avatar is not configured yet. Animation integration is still pending.", this);
        }
        else if (animator.runtimeAnimatorController == null)
        {
            Debug.LogWarning("Jaguar's Humanoid rig exists, but no animation controller is assigned yet.", this);
        }

        Debug.Log($"Jaguar UMA mesh verified: {renderers.Length} skinned renderer(s), with bone weights and a rig.", this);
    }

    private void Fail(string reason)
    {
        Debug.LogError("JAGUAR CHARACTER VALIDATION FAILED: " + reason, this);
        enabled = false;
    }
}
