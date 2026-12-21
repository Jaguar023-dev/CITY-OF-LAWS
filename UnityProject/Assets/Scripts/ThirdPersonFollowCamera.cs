using UnityEngine;
using UnityEngine.InputSystem;

/// <summary>
/// Lightweight follow camera. A right-side touch drag rotates the view on Android;
/// right mouse drag provides the same control in the Editor.
/// Uses the new Input System.
/// </summary>
public sealed class ThirdPersonFollowCamera : MonoBehaviour
{
    [SerializeField] public Transform target;
    [SerializeField, Min(1f)] private float distance = 5.2f;
    [SerializeField, Min(0.1f)] private float height = 0.15f;
    [SerializeField] private float pitch = 12f;
    [SerializeField] private float minPitch = -12f;
    [SerializeField] private float maxPitch = 55f;
    [SerializeField] private float touchSensitivity = 0.16f;
    [SerializeField] private float mouseSensitivity = 0.08f;
    [SerializeField] private float followSharpness = 14f;
    [SerializeField] private LayerMask collisionMask = ~0;

    private float yaw;
    private int lookFingerId = -1;
    private readonly RaycastHit[] cameraHits = new RaycastHit[16];

    private void Start()
    {
        if (target != null)
            yaw = target.eulerAngles.y;
    }

    private void LateUpdate()
    {
        if (target == null)
            return;

        ReadLookInput();
        pitch = Mathf.Clamp(pitch, minPitch, maxPitch);
        Quaternion rotation = Quaternion.Euler(pitch, yaw, 0f);
        Vector3 pivot = target.position + Vector3.up * height;
        Vector3 desiredPosition = pivot - rotation * Vector3.forward * distance;

        Vector3 ray = desiredPosition - pivot;
        float rayLength = ray.magnitude;
        if (rayLength > 0.001f)
        {
            float nearestDistance = rayLength;
            int hitCount = Physics.SphereCastNonAlloc(pivot, 0.22f, ray.normalized, cameraHits, rayLength,
                collisionMask, QueryTriggerInteraction.Ignore);
            for (int i = 0; i < hitCount; i++)
            {
                var hit = cameraHits[i];
                // Ignore Jaguar's own CharacterController and generated UMA body.
                if (hit.collider == null || hit.collider.transform.IsChildOf(target.root))
                    continue;
                nearestDistance = Mathf.Min(nearestDistance, hit.distance);
            }
            if (nearestDistance < rayLength)
                desiredPosition = pivot + ray.normalized * Mathf.Max(0.45f, nearestDistance - 0.12f);
        }

        float blend = 1f - Mathf.Exp(-followSharpness * Time.deltaTime);
        transform.position = Vector3.Lerp(transform.position, desiredPosition, blend);
        transform.rotation = rotation;
    }

    private void ReadLookInput()
    {
        var touchscreen = Touchscreen.current;
        if (touchscreen != null)
        {
            foreach (var touch in touchscreen.touches)
            {
                int id = touch.touchId.ReadValue();
                Vector2 position = touch.position.ReadValue();
                bool inSprintZone = position.x >= Screen.width * 0.72f && position.y <= 165f;

                if (touch.press.wasPressedThisFrame && lookFingerId == -1 &&
                    position.x > Screen.width * 0.52f && !inSprintZone)
                    lookFingerId = id;

                if (id != lookFingerId)
                    continue;

                if (touch.press.wasReleasedThisFrame || !touch.press.isPressed)
                {
                    lookFingerId = -1;
                    continue;
                }

                Vector2 delta = touch.delta.ReadValue();
                yaw += delta.x * touchSensitivity;
                pitch -= delta.y * touchSensitivity;
            }
        }

        if (lookFingerId == -1 && Mouse.current != null && Mouse.current.rightButton.isPressed)
        {
            Vector2 delta = Mouse.current.delta.ReadValue();
            yaw += delta.x * mouseSensitivity;
            pitch -= delta.y * mouseSensitivity;
        }
    }
}
