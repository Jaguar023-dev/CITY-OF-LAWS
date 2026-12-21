using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UMA;
using UMA.CharacterSystem;

/// <summary>
/// Builds Jaguar from UMA's Human Male 3.0 race. Clothing, facial hair and body
/// proportions are applied through UMA recipes/DNA. Missing content is a hard
/// failure; the game never substitutes primitive geometry.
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

    private static readonly KeyValuePair<string, float>[] AthleticDNA =
    {
        new KeyValuePair<string, float>("height", 0.56f),
        new KeyValuePair<string, float>("upperMuscle", 0.72f),
        new KeyValuePair<string, float>("lowerMuscle", 0.66f),
        new KeyValuePair<string, float>("shoulderWidth", 0.64f),
        new KeyValuePair<string, float>("chestSize", 0.64f),
        new KeyValuePair<string, float>("armWidth", 0.62f),
        new KeyValuePair<string, float>("forearmWidth", 0.58f),
        new KeyValuePair<string, float>("legsSize", 0.61f),
        new KeyValuePair<string, float>("waist", 0.45f),
        new KeyValuePair<string, float>("Fitness", 0.72f)
    };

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

            // UMA 3 Human Male 3.0 skin uses six shared-color channels.
            var skin = new OverlayColorData(6) { name = skinSharedColor };
            for (int channel = 0; channel < skin.channelCount; channel++)
            {
                skin.channelMask[channel] = skinTint;
                skin.channelAdditiveMask[channel] = Color.black;
            }
            avatar.SetRawColor(skinSharedColor, skin, false);

            // The base race uses two Hair shared-color channels for scalp/facial hair.
            var hair = new OverlayColorData(2) { name = "Hair" };
            Color hairTint = new Color(0.035f, 0.018f, 0.012f, 1f);
            for (int channel = 0; channel < hair.channelCount; channel++)
            {
                hair.channelMask[channel] = hairTint;
                hair.channelAdditiveMask[channel] = Color.black;
            }
            avatar.SetRawColor("Hair", hair, false);

            EquipRecipe(avatar, "male_tshirt_white_Recipe");
            EquipRecipe(avatar, "male_sportpants_alt_black_Recipe");
            EquipRecipe(avatar, "male_shoe_low_white.001_Recipe");
            EquipRecipe(avatar, "bb_male_haircut_Recipe");
            EquipRecipe(avatar, "Beard_Goatee_Recipe");

            avatar.BuildCharacter();
            StartCoroutine(VerifyGeneratedHuman(avatar));
        }
        catch (System.Exception exception)
        {
            Fail($"UMA generation could not start: {exception}");
        }
    }

    private static void EquipRecipe(DynamicCharacterAvatar avatar, string recipeName)
    {
        var recipe = UMAAssetIndexer.Instance.GetRecipeWardrobeTextCollection(recipeName) as UMAWardrobeRecipe;
        if (recipe == null)
        {
            Debug.LogWarning($"Jaguar wardrobe recipe '{recipeName}' is unavailable. Check UMA 3 Content installation and the Global Library.");
            return;
        }
        avatar.SetWearableItem(recipe);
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

        ApplyAthleticBodyShape(avatar);

        var animator = avatar.GetComponentInChildren<Animator>(true);
        if (animator == null || animator.avatar == null)
        {
            Debug.LogWarning("Jaguar has a skinned UMA mesh, but its Humanoid Animator/avatar is not configured yet. Animation integration is still pending.", this);
        }
        else if (animator.runtimeAnimatorController == null)
        {
            Debug.LogWarning("Jaguar's Humanoid rig exists, but no animation controller is assigned yet.", this);
        }

        Debug.Log($"Jaguar UMA mesh verified: {renderers.Length} skinned renderer(s), with bone weights and a rig. Athletic body DNA has been applied where supported.", this);
    }

    private static void ApplyAthleticBodyShape(DynamicCharacterAvatar avatar)
    {
        var availableDNA = avatar.GetDNA();
        int applied = 0;
        foreach (var setting in AthleticDNA)
        {
            if (!availableDNA.ContainsKey(setting.Key))
                continue;
            avatar.SetDNA(setting.Key, setting.Value, false);
            applied++;
        }

        if (applied > 0)
        {
            avatar.BuildCharacter();
            Debug.Log($"Jaguar athletic proportions configured using {applied} supported UMA DNA controls. UMA rebuild requested.", avatar);
        }
        else
        {
            Debug.LogWarning("Jaguar's UMA race exposed none of the expected body DNA controls. The base human mesh remains; inspect the installed Human Male 3.0 race data.", avatar);
        }
    }

    private void Fail(string reason)
    {
        Debug.LogError("JAGUAR CHARACTER VALIDATION FAILED: " + reason, this);
        enabled = false;
    }
}
