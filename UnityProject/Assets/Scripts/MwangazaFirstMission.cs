using UnityEngine;

/// <summary>
/// First offline story objective for the Mwangaza prototype: guide Jaguar to the
/// guest house after arriving in the city. This is gameplay UI, not a substitute
/// for the planned voiced introduction.
/// </summary>
[DisallowMultipleComponent]
public sealed class MwangazaFirstMission : MonoBehaviour
{
    [SerializeField] private Transform waypoint;
    [SerializeField] private float arrivalDistance = 5.5f;

    private bool completed;
    private GUIStyle panelStyle;
    private GUIStyle headingStyle;
    private GUIStyle bodyStyle;

    public void SetWaypoint(Transform destination)
    {
        waypoint = destination;
    }

    public bool IsCompleted => completed;

    public void RestoreCompleted(bool value)
    {
        completed = value;
    }

    public void CompleteGuestHouseObjective()
    {
        if (completed)
            return;
        completed = true;
        Debug.Log("CITY OF LAWS: Jaguar reached the Mwangaza Guest House. First objective complete.", this);
    }

    private void OnGUI()
    {
        if (panelStyle == null)
        {
            panelStyle = new GUIStyle(GUI.skin.box)
            {
                alignment = TextAnchor.UpperLeft,
                padding = new RectOffset(14, 14, 10, 10),
                fontSize = Mathf.Clamp(Screen.width / 48, 13, 19)
            };
            headingStyle = new GUIStyle(GUI.skin.label)
            {
                fontSize = Mathf.Clamp(Screen.width / 45, 14, 20),
                fontStyle = FontStyle.Bold,
                normal = { textColor = new Color(0.35f, 0.88f, 1f) }
            };
            bodyStyle = new GUIStyle(GUI.skin.label)
            {
                fontSize = Mathf.Clamp(Screen.width / 58, 12, 16),
                wordWrap = true,
                normal = { textColor = Color.white }
            };
        }

        Rect safe = Screen.safeArea;
        safe.y = Screen.height - safe.yMax; // Convert bottom-left safe-area coordinates to OnGUI's top-left origin.
        float width = Mathf.Min(330f, safe.width - 28f);
        float x = safe.xMin + 14f;
        float y = safe.yMin + 14f;
        GUI.Box(new Rect(x, y, width, 104f), GUIContent.none, panelStyle);
        GUI.Label(new Rect(x + 12f, y + 8f, width - 24f, 26f),
            completed ? "MWANGAZA CITY" : "FIRST DAY IN MWANGAZA", headingStyle);

        string objective;
        if (completed)
        {
            objective = "Objective complete: You reached the guest house. Explore Mwangaza City.";
        }
        else if (waypoint == null)
        {
            objective = "Find a place to stay.";
        }
        else
        {
            Vector3 offset = waypoint.position - transform.position;
            offset.y = 0f;
            float distance = offset.magnitude;
            float angle = Vector3.SignedAngle(transform.forward, offset.normalized, Vector3.up);
            string direction = Mathf.Abs(angle) < 25f ? "AHEAD" : angle > 0f ? "RIGHT" : "LEFT";
            objective = $"Find the Mwangaza Guest House\n{direction}  |  {Mathf.CeilToInt(distance)} m";
        }

        GUI.Label(new Rect(x + 12f, y + 38f, width - 24f, 58f), objective, bodyStyle);

        string controls = "LEFT SIDE: MOVE     RIGHT SIDE: LOOK";
        GUI.Label(new Rect(safe.xMin + 14f, safe.yMax - 34f, safe.width - 28f, 24f), controls, bodyStyle);
    }
}
