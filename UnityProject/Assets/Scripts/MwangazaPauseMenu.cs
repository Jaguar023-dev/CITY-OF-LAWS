using UnityEngine;
using UnityEngine.InputSystem;

/// <summary>Simple offline pause overlay for the first Android debug build.</summary>
[DisallowMultipleComponent]
public sealed class MwangazaPauseMenu : MonoBehaviour
{
    private bool paused;
    private GUIStyle buttonStyle;
    private GUIStyle titleStyle;

    private void Update()
    {
        if (Keyboard.current != null && Keyboard.current.escapeKey.wasPressedThisFrame)
            SetPaused(!paused);
    }

    private void OnGUI()
    {
        if (buttonStyle == null)
        {
            buttonStyle = new GUIStyle(GUI.skin.button)
            {
                fontSize = Mathf.Clamp(Screen.width / 48, 15, 22),
                fontStyle = FontStyle.Bold
            };
            titleStyle = new GUIStyle(GUI.skin.label)
            {
                alignment = TextAnchor.MiddleCenter,
                fontSize = Mathf.Clamp(Screen.width / 34, 20, 30),
                fontStyle = FontStyle.Bold,
                normal = { textColor = Color.white }
            };
        }

        if (!paused)
        {
            Rect pauseRect = new Rect(18f, 18f, 88f, 48f);
            if (GUI.Button(pauseRect, "PAUSE", buttonStyle))
                SetPaused(true);
            return;
        }

        float width = Mathf.Min(380f, Screen.width - 40f);
        float height = 230f;
        Rect panel = new Rect((Screen.width - width) * 0.5f, (Screen.height - height) * 0.5f, width, height);
        GUI.Box(panel, GUIContent.none);
        GUI.Label(new Rect(panel.x + 16f, panel.y + 20f, width - 32f, 44f), "CITY OF LAWS", titleStyle);

        Rect resume = new Rect(panel.x + 34f, panel.y + 88f, width - 68f, 52f);
        if (GUI.Button(resume, "RESUME GAME", buttonStyle))
            SetPaused(false);

        Rect save = new Rect(panel.x + 34f, panel.y + 151f, width - 68f, 52f);
        if (GUI.Button(save, "SAVE & RESUME", buttonStyle))
        {
            var saveSystem = GetComponent<MwangazaSaveSystem>();
            if (saveSystem != null)
                saveSystem.SaveLocalProgress();
            SetPaused(false);
        }
    }

    private void SetPaused(bool value)
    {
        paused = value;
        Time.timeScale = paused ? 0f : 1f;
        if (paused)
        {
            var saveSystem = GetComponent<MwangazaSaveSystem>();
            if (saveSystem != null)
                saveSystem.SaveLocalProgress();
        }
    }

    private void OnDestroy()
    {
        if (paused)
            Time.timeScale = 1f;
    }
}
