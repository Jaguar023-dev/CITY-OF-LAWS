using UnityEngine;

/// <summary>
/// Lightweight follow camera. A right-side touch drag rotates the view on Android;
/// right mouse drag provides the same control in the Editor.
/// </summary>
public sealed class ThirdPersonFollowCamera : MonoBehaviour
{
    [SerializeField] public Transform target;
    [SerializeField, Min(1f)] private float distance = 5.2f;
    [SerializeField, Min(0.1f)] private float height = 1.55f;
    [SerializeField] private float pitch = 12f;
    [SerializeField] private float minPitch = -12f;
    [SerializeField] private float maxPitch = 55f;
    [SerializeField] private float touchSensitivity = 0.16f;
    [SerializeField] private float mouseSensitivity = 3.2f;
    [SerializeField] private float followSharpness = 14f;
    [SerializeField] private LayerMask collisionMask = ~0;

    private float yaw;
    private int lookFingerId = -1;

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
        if (rayLength > 0.001f && Physics.SphereCast(pivot, 0.22f, ray.normalized, out RaycastHit hit,
                rayLength, collisionMask, QueryTriggerInteraction.Ignore))
        {
            desiredPosition = pivot + ray.normalized * Mathf.Max(0.45f, hit.distance - 0.12f);
        }

        float blend = 1f - Mathf.Exp(-followSharpness * Time.deltaTime);
        transform.position = Vector3.Lerp(transform.position, desiredPosition, blend);
        transform.rotation = rotation;
    }

    private void ReadLookInput()
    {
        if (Input.touchCount == 0)
        {
            lookFingerId = -1;
            if (Input.GetMouseButton(1))
            {
                yaw += Input.GetAxis("Mouse X") * mouseSensitivity;
                pitch -= Input.GetAxis("Mouse Y") * mouseSensitivity;
            }
            return;
        }

        for (int i = 0; i < Input.touchCount; i++)
        {
            Touch touch = Input.GetTouch(i);
            if (touch.phase == TouchPhase.Began && lookFingerId == -1 && touch.position.x > Screen.width * 0.52f)
                lookFingerId = touch.fingerId;

            if (touch.fingerId != lookFingerId)
                continue;

            if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
            {
                lookFingerId = -1;
                continue;
            }

            yaw += touch.deltaPosition.x * touchSensitivity;
            pitch -= touch.deltaPosition.y * touchSensitivity;
        }
    }
}
