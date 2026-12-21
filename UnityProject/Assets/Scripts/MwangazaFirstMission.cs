using UnityEngine;

/// <summary>First story objective: arrive in Mwangaza and find somewhere to stay.</summary>
[DisallowMultipleComponent]
public sealed class MwangazaFirstMission : MonoBehaviour
{
    [SerializeField] private Transform waypoint;
    [SerializeField, Min(1f)] private float arrivalDistance = 5.5f;
    [SerializeField, Min(0f)] private float introductionDuration = 6f;
    private bool completed;
    private float introductionEndsAt;
    private GUIStyle panelStyle, headingStyle, bodyStyle;
    public bool IsCompleted => completed;
    public Transform Waypoint => waypoint;
    public void SetWaypoint(Transform destination) => waypoint = destination;
    public void RestoreCompleted(bool value) => completed = value;
    private void Start() => introductionEndsAt = Time.unscaledTime + introductionDuration;

    public void CompleteGuestHouseObjective()
    {
        if (completed) return;
        completed = true;
        var beacon = waypoint != null ? waypoint.GetComponent<MwangazaWaypointBeacon>() : null;
        if (beacon != null) beacon.SetVisible(false);
        Debug.Log("CITY OF LAWS: Jaguar reached the Mwangaza Guest House. First objective complete.", this);
    }

    private void OnGUI()
    {
        if (panelStyle == null)
        {
            panelStyle = new GUIStyle(GUI.skin.box) { alignment = TextAnchor.UpperLeft, padding = new RectOffset(14, 14, 10, 10), fontSize = Mathf.Clamp(Screen.width / 48, 13, 19) };
            headingStyle = new GUIStyle(GUI.skin.label) { fontSize = Mathf.Clamp(Screen.width / 45, 14, 20), fontStyle = FontStyle.Bold, normal = { textColor = new Color(0.35f, 0.88f, 1f) } };
            bodyStyle = new GUIStyle(GUI.skin.label) { fontSize = Mathf.Clamp(Screen.width / 58, 12, 16), wordWrap = true, normal = { textColor = Color.white } };
        }
        Rect safe = Screen.safeArea;
        safe.y = Screen.height - safe.yMax;
        float width = Mathf.Max(180f, Mathf.Min(350f, safe.width - 28f));
        float x = safe.xMin + 14f, y = safe.yMin + 14f;
        bool introducing = Time.unscaledTime < introductionEndsAt && !completed;
        float panelHeight = introducing ? 142f : 112f;
        GUI.Box(new Rect(x, y, width, panelHeight), GUIContent.none, panelStyle);
        GUI.Label(new Rect(x + 12f, y + 8f, width - 24f, 26f),
            completed ? "MWANGAZA CITY" : introducing ? "CITY OF LAWS" : "FIRST DAY IN MWANGAZA", headingStyle);
        string message;
        if (completed)
            message = "MISSION COMPLETE\nYou found the Mwangaza Guest House. Your life in the city begins here.";
        else if (introducing)
            message = "You have just arrived in Mwangaza City. You have little money, no home and no vehicle. Find the guest house and secure a place to stay.";
        else if (waypoint == null)
            message = "Find a place to stay.";
        else
        {
            Vector3 offset = waypoint.position - transform.position;
            offset.y = 0f;
            float distance = offset.magnitude;
            float angle = Vector3.SignedAngle(transform.forward, offset.normalized, Vector3.up);
            string direction = Mathf.Abs(angle) < 25f ? "AHEAD" : angle > 0f ? "RIGHT" : "LEFT";
            message = $"OBJECTIVE: Find Mwangaza Guest House\n{direction}  |  {Mathf.CeilToInt(distance)} m";
        }
        GUI.Label(new Rect(x + 12f, y + 38f, width - 24f, panelHeight - 46f), message, bodyStyle);
    }
}
