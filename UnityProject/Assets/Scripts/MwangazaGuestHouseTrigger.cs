using UnityEngine;

/// <summary>Completes Jaguar's first objective when he reaches the guest-house entrance.</summary>
[DisallowMultipleComponent]
public sealed class MwangazaGuestHouseTrigger : MonoBehaviour
{
    private void OnTriggerEnter(Collider other)
    {
        var mission = other.GetComponentInParent<MwangazaFirstMission>();
        if (mission != null)
            mission.CompleteGuestHouseObjective();
    }
}
