using UnityEngine;

/// <summary>
/// Offline top-down Mwangaza minimap. The map camera tracks Jaguar and rotates
/// with his heading; the player's marker remains centred on the display.
/// Uses OnGUI so no paid or extra UI package is required.
/// </summary>
[DisallowMultipleComponent]
public sealed class MwangazaMinimapFollow : MonoBehaviour
{
    public Transform target;
    public Camera mapCamera;

    [SerializeField, Min(64)] private int textureSize = 256;
    [SerializeField, Min(10f)] private float viewRadius = 42f;
    [SerializeField, Min(10f)] private float cameraHeight = 48f;
    [SerializeField] private Vector2 displaySize = new Vector2(190f, 190f);

    private RenderTexture mapTexture;

    private void Awake()
    {
        if (mapCamera == null)
            mapCamera = GetComponent<Camera>();
        if (mapCamera == null)
        {
            Debug.LogError("Mwangaza minimap camera is missing.", this);
            enabled = false;
            return;
        }

        mapTexture = new RenderTexture(textureSize, textureSize, 16, RenderTextureFormat.ARGB32)
        {
            name = "Mwangaza Offline Minimap",
            useMipMap = false,
            autoGenerateMips = false
        };
        mapTexture.Create();
        mapCamera.targetTexture = mapTexture;
        mapCamera.orthographic = true;
        mapCamera.orthographicSize = viewRadius;
        mapCamera.clearFlags = CameraClearFlags.SolidColor;
        mapCamera.backgroundColor = new Color(0.10f, 0.13f, 0.15f, 1f);
        mapCamera.nearClipPlane = 0.1f;
        mapCamera.farClipPlane = 120f;
    }

    private void LateUpdate()
    {
        if (target == null || mapCamera == null)
            return;

        mapCamera.orthographicSize = viewRadius;
        mapCamera.transform.position = target.position + Vector3.up * cameraHeight;
        mapCamera.transform.rotation = Quaternion.Euler(90f, target.eulerAngles.y, 0f);
    }

    private void OnGUI()
    {
        if (mapTexture == null)
            return;

        float width = Mathf.Min(displaySize.x, Screen.width * 0.38f);
        float height = width;
        float x = Screen.width - width - 18f;
        float y = 18f;
        Rect outer = new Rect(x, y, width, height);

        GUI.color = new Color(0.035f, 0.045f, 0.055f, 0.94f);
        GUI.DrawTexture(outer, Texture2D.whiteTexture);
        GUI.color = Color.white;

        Rect mapRect = new Rect(x + 4f, y + 4f, width - 8f, height - 8f);
        GUI.DrawTexture(mapRect, mapTexture, ScaleMode.ScaleToFit, false);

        float markerSize = Mathf.Clamp(width * 0.055f, 8f, 12f);
        Rect marker = new Rect(x + width * 0.5f - markerSize * 0.5f,
            y + height * 0.5f - markerSize * 0.5f, markerSize, markerSize);
        GUI.color = new Color(0.1f, 0.85f, 1f, 1f);
        GUI.DrawTexture(marker, Texture2D.whiteTexture);
        GUI.color = Color.white;

        GUI.Label(new Rect(x + 8f, y + 5f, width - 16f, 18f), "MWANGAZA CITY");
    }

    private void OnDestroy()
    {
        if (mapCamera != null && mapCamera.targetTexture == mapTexture)
            mapCamera.targetTexture = null;
        if (mapTexture != null)
        {
            mapTexture.Release();
            Destroy(mapTexture);
        }
    }
}
