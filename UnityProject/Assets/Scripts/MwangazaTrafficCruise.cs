using UnityEngine;

/// <summary>
/// Simple deterministic offline traffic cruise for the prototype street.
/// Vehicles loop along the main road and do not depend on network services.
/// </summary>
[DisallowMultipleComponent]
public sealed class MwangazaTrafficCruise : MonoBehaviour
{
    [SerializeField, Range(-1f, 1f)] private float direction = 1f;
    [SerializeField, Min(1f)] private float speed = 6.5f;
    [SerializeField] private float lowerBound = -65f;
    [SerializeField] private float upperBound = 82f;

    public void Configure(float travelDirection, float travelSpeed, float minZ, float maxZ)
    {
        direction = travelDirection >= 0f ? 1f : -1f;
        speed = Mathf.Max(1f, travelSpeed);
        lowerBound = minZ;
        upperBound = maxZ;
        transform.rotation = Quaternion.Euler(0f, direction > 0f ? 0f : 180f, 0f);
    }

    private void Update()
    {
        Vector3 position = transform.position;
        position.z += direction * speed * Time.deltaTime;
        float span = Mathf.Max(1f, upperBound - lowerBound);
        if (direction > 0f && position.z > upperBound)
            position.z = lowerBound + Mathf.Repeat(position.z - upperBound, span);
        else if (direction < 0f && position.z < lowerBound)
            position.z = upperBound - Mathf.Repeat(lowerBound - position.z, span);
        transform.position = position;
    }
}
