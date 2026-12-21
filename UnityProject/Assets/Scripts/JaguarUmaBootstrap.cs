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

    private void Start()
    {
        var avatar = GetComponent<DynamicCharacterAvatar>();
        if (avatar == null)
        {
            Debug.LogError("Jaguar UMA setup failed: DynamicCharacterAvatar is missing.", this);
            enabled = false;
            return;
        }

        if (UMAAssetIndexer.Instance == null)
        {
            Debug.LogError("Jaguar UMA setup failed: UMA Global Library is not initialised. Install UMA 3 Content and build the Global Library.", this);
            enabled = false;
            return;
        }

        try
        {
            if (!avatar.ChangeRace(raceName))
            {
                Debug.LogError($"Jaguar UMA setup failed: UMA could not select race '{raceName}'. Check the installed UMA 3 race content.", this);
                enabled = false;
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
            Debug.Log("Jaguar UMA generation requested. Waiting for the generated skinned character; no primitive fallback is permitted.", this);
        }
        catch (System.Exception exception)
        {
            Debug.LogError($"Jaguar UMA generation failed: {exception.Message}", this);
            enabled = false;
        }
    }
}
