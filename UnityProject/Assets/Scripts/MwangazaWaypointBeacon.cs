using UnityEngine;

/// <summary>Offline 3D navigation beacon for the first mission destination.</summary>
[DisallowMultipleComponent]
public sealed class MwangazaWaypointBeacon : MonoBehaviour
{
    [SerializeField] private float pulseHeight = 0.55f;
    [SerializeField] private float ringRadius = 2.1f;
    private Renderer beamRenderer, ringRenderer;
    private Material beamMaterial, ringMaterial;
    private Vector3 basePosition;
    private bool visible = true;

    private void Awake()
    {
        basePosition = transform.position;
        beamMaterial = MakeMaterial(new Color(0.12f, 0.78f, 1f, 0.72f));
        ringMaterial = MakeMaterial(new Color(0.12f, 0.88f, 1f, 0.9f));
        var beam = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        beam.name = "Guest House waypoint beam";
        beam.transform.SetParent(transform, false);
        beam.transform.localPosition = new Vector3(0f, 3.2f, 0f);
        beam.transform.localScale = new Vector3(0.10f, 3.2f, 0.10f);
        beamRenderer = beam.GetComponent<Renderer>();
        beamRenderer.sharedMaterial = beamMaterial;
        var collider = beam.GetComponent<Collider>();
        if (collider != null) Destroy(collider);
        var ring = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        ring.name = "Guest House waypoint ground ring";
        ring.transform.SetParent(transform, false);
        ring.transform.localPosition = new Vector3(0f, 0.08f, 0f);
        ring.transform.localScale = new Vector3(ringRadius * 2f, 0.035f, ringRadius * 2f);
        ringRenderer = ring.GetComponent<Renderer>();
        ringRenderer.sharedMaterial = ringMaterial;
        collider = ring.GetComponent<Collider>();
        if (collider != null) Destroy(collider);
    }

    private void Update()
    {
        if (!visible) return;
        float pulse = 0.5f + 0.5f * Mathf.Sin(Time.time * 2.4f);
        transform.position = basePosition + Vector3.up * (pulse * pulseHeight * 0.12f);
        Color beam = beamMaterial.color;
        beam.a = 0.38f + pulse * 0.48f;
        beamMaterial.color = beam;
        Color ring = ringMaterial.color;
        ring.a = 0.5f + pulse * 0.45f;
        ringMaterial.color = ring;
    }

    public void SetVisible(bool value)
    {
        visible = value;
        if (beamRenderer != null) beamRenderer.enabled = value;
        if (ringRenderer != null) ringRenderer.enabled = value;
    }

    private static Material MakeMaterial(Color color)
    {
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        var material = new Material(shader) { color = color };
        if (material.HasProperty("_EmissionColor")) material.SetColor("_EmissionColor", color * 1.6f);
        return material;
    }

    private void OnDestroy()
    {
        if (beamMaterial != null) Destroy(beamMaterial);
        if (ringMaterial != null) Destroy(ringMaterial);
    }
}
