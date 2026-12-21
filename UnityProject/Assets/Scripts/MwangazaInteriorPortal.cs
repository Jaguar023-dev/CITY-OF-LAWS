using UnityEngine;

/// <summary>
/// Offline doorway trigger that moves the player between a city building entrance
/// and its bundled cutaway interior scene dressing.
/// </summary>
[DisallowMultipleComponent]
public sealed class MwangazaInteriorPortal : MonoBehaviour
{
    [SerializeField] private Transform destination;
    private bool transferring;

    public void Configure(Transform target) { destination = target; }

    private void OnTriggerEnter(Collider other)
    {
        if (transferring || destination == null) return;
        var controller = other.GetComponent<CharacterController>();
        if (controller == null) return;
        transferring = true;
        controller.enabled = false;
        other.transform.SetPositionAndRotation(destination.position, destination.rotation);
        controller.enabled = true;
        transferring = false;
    }
}
