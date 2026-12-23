extends Node

const SAVE_PATH := "user://city_of_laws_save.json"
const SAVE_VERSION := 1

signal save_completed(success: bool, message: String)

func save_game(player: Node3D) -> bool:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        save_completed.emit(false, "Save failed: mission state is unavailable.")
        return false
    if player == null or not is_instance_valid(player):
        save_completed.emit(false, "Cannot save: player is unavailable.")
        return false

    var payload := {
        "version": SAVE_VERSION,
        "player_position": {
            "x": player.global_position.x,
            "y": player.global_position.y,
            "z": player.global_position.z
        },
        "mission_objective": mission_state.get("current_objective"),
        "completed_interactions": mission_state.get("completed_interactions"),
        "saved_at_play_session": Time.get_ticks_msec()
    }

    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        save_completed.emit(false, "Save failed: local storage could not be opened.")
        return false

    file.store_string(JSON.stringify(payload, "\t"))
    file.close()
    save_completed.emit(true, "Game saved on this device.")
    return true

func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}

    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return {}

    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return {}
    if int(parsed.get("version", 0)) != SAVE_VERSION:
        return {}
    return parsed

func apply_saved_mission(data: Dictionary) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    if data.has("mission_objective"):
        mission_state.set("current_objective", str(data["mission_objective"]))
    var saved_interactions: Variant = data.get("completed_interactions", [])
    if saved_interactions is Array:
        var completed: Array = mission_state.get("completed_interactions")
        completed.clear()
        for item in saved_interactions:
            completed.append(str(item))
