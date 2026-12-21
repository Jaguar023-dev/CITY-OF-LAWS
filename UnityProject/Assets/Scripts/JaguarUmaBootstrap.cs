using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UMA;
using UMA.CharacterSystem;

/// <summary>
/// Builds Jaguar from UMA's Human Male 3.0 race. The race, required wardrobe,
/// indexed UMA library, skinned mesh and Humanoid animation controller are all
/// mandatory. Missing content is a hard failure; no primitive substitute exists.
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

    private static readonly string[] RequiredWardrobe =
    {
        "male_tshirt_white_Recipe",
        "male_sportpants_alt_black_Recipe",
        "male_shoe_low_white.001_Recipe",
        "bb_male_haircut_Recipe",
        "Beard_Goatee_Recipe"
    };

    private void Start()
    {
        var avatar = GetComponent<DynamicCharacterAvatar>();
        var indexer = UMAAssetIndexer.Instance;
        if (indexer == null)
        {
            Fail("UMA Global Library is unavailable. Install UMA 3 Content, open UMA > Welcome to UMA, and rebuild the UMA Library.");
            return;
        }

        try
        {
            if (!avatar.ChangeRace(raceName))
            {
                Fail($"UMA could not select race '{raceName}'. Confirm Human Male 3.0 is installed and indexed in the Global Library.");
                return;
            }

            var missing = new List<string>();
            foreach (string recipeName in RequiredWardrobe)
            {
                var recipe = indexer.GetRecipeWardrobeTextCollection(recipeName) as UMAWardrobeRecipe;
                if (recipe == null)
                    missing.Add(recipeName);
                else
                    avatar.SetWearableItem(recipe);
            }

            if (missing.Count > 0)
            {
                Fail("Required Jaguar UMA wardrobe recipes are missing from the Global Library: " +
                    string.Join(", ", missing) + ". Rebuild the UMA Library after installing UMA 3 Content.");
                return;
            }

            var skin = new OverlayColorData(6) { name = skinSharedColor };
            for (int channel = 0; channel < skin.channelCount; channel++)
            {
                skin.channelMask[channel] = skinTint;
                skin.channelAdditiveMask[channel] = Color.black;
            }
            avatar.SetRawColor(skinSharedColor, skin, false);

            var hair = new OverlayColorData(2) { name = "Hair" };
            Color hairTint = new Color(0.035f, 0.018f, 0.012f, 1f);
            for (int channel = 0; channel < hair.channelCount; channel++)
            {
                hair.channelMask[channel] = hairTint;
                hair.channelAdditiveMask[channel] = Color.black;
            }
            avatar.SetRawColor("Hair", hair, false);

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
            Fail("UMA did not produce a bone-weighted human mesh before timeout. Check the Human Male 3.0 race, content installation and Global Library. No primitive fallback was created.");
            yield break;
        }

        ApplyAthleticBodyShape(avatar);

        var animator = avatar.GetComponentInChildren<Animator>(true);
        if (animator == null || animator.avatar == null || !animator.avatar.isHuman)
        {
            Fail("Jaguar's UMA mesh exists, but UMA did not generate a valid Humanoid Animator Avatar. Jaguar is not accepted as playable.");
            yield break;
        }

        if (animator.runtimeAnimatorController == null)
        {
            Fail("Jaguar's Humanoid rig has no locomotion controller. Install UMA 3 Content and assign the UMA3/Animation/Locomotion.controller asset.");
            yield break;
        }

        Debug.Log($"Jaguar UMA verified: {renderers.Length} skinned renderer(s), weighted skeleton and Humanoid Animator with locomotion controller.", this);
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

        if (applied == 0)
        {
            Debug.LogError("Jaguar UMA race exposed none of the configured athletic DNA controls. Check that the Human Male 3.0 race and DNA content are installed.", avatar);
            return;
        }

        avatar.BuildCharacter();
        Debug.Log($"Jaguar athletic body proportions configured with {applied} supported UMA DNA controls.", avatar);
    }

    private void Fail(string reason)
    {
        Debug.LogError("JAGUAR CHARACTER VALIDATION FAILED: " + reason, this);
        enabled = false;
    }
}
