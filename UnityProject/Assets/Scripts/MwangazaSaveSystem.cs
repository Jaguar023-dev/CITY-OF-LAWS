using UnityEngine;

/// <summary>
/// Local-only save data for the Mwangaza prototype. Uses PlayerPrefs on the
/// device; no account, cloud service or network access is required.
/// </summary>
[DisallowMultipleComponent]
public sealed class MwangazaSaveSystem : MonoBehaviour
{
    private const string HasSaveKey = "COL_MWANGAZA_HAS_SAVE";
    private const string PosXKey = "COL_MWANGAZA_POS_X";
    private const string PosYKey = "COL_MWANGAZA_POS_Y";
    private const string PosZKey = "COL_MWANGAZA_POS_Z";
    private const string RotYKey = "COL_MWANGAZA_ROT_Y";
    private const string MissionKey = "COL_MWANGAZA_GUEST_HOUSE_DONE";

    [SerializeField, Min(3f)] private float saveInterval = 12f;
    private MwangazaFirstMission mission;
    private float nextSaveTime;

    private void Start()
    {
        mission = GetComponent<MwangazaFirstMission>();
        LoadLocalSave();
        nextSaveTime = Time.unscaledTime + saveInterval;
    }

    private void Update()
    {
        if (Time.unscaledTime >= nextSaveTime)
        {
            SaveLocalProgress();
            nextSaveTime = Time.unscaledTime + saveInterval;
        }
    }

    private void OnApplicationPause(bool paused)
    {
        if (paused)
            SaveLocalProgress();
    }

    private void OnApplicationQuit()
    {
        SaveLocalProgress();
    }

    public void SaveLocalProgress()
    {
        Vector3 position = transform.position;
        PlayerPrefs.SetInt(HasSaveKey, 1);
        PlayerPrefs.SetFloat(PosXKey, position.x);
        PlayerPrefs.SetFloat(PosYKey, position.y);
        PlayerPrefs.SetFloat(PosZKey, position.z);
        PlayerPrefs.SetFloat(RotYKey, transform.eulerAngles.y);
        PlayerPrefs.SetInt(MissionKey, mission != null && mission.IsCompleted ? 1 : 0);
        PlayerPrefs.Save();
    }

    private void LoadLocalSave()
    {
        if (PlayerPrefs.GetInt(HasSaveKey, 0) != 1)
            return;

        transform.position = new Vector3(
            PlayerPrefs.GetFloat(PosXKey, transform.position.x),
            PlayerPrefs.GetFloat(PosYKey, transform.position.y),
            PlayerPrefs.GetFloat(PosZKey, transform.position.z));
        transform.rotation = Quaternion.Euler(0f,
            PlayerPrefs.GetFloat(RotYKey, transform.eulerAngles.y), 0f);

        if (mission != null)
            mission.RestoreCompleted(PlayerPrefs.GetInt(MissionKey, 0) == 1);

        Debug.Log("CITY OF LAWS: Local offline progress restored.", this);
    }
}
