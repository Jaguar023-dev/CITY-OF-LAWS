extends Node

const SAVE_PATH := "user://city_of_laws_save.json"
const SAVE_VERSION := 5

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
        "gameplay_state": mission_state.call("get_gameplay_save_state"),
        "phone_state": _get_phone_state(),
        "batch10_state": _get_batch10_state(),
        "completed_interactions": mission_state.get("completed_interactions"),
        "civilian_state": _collect_civilian_state(),
        "city_time_hours": _get_city_time_hours(),
        "emergency_services_state": _get_emergency_services_state(),
        "environment_state": _get_environment_state(),
        "saved_at_play_session": Time.get_ticks_msec()
    }

    var temp_path := SAVE_PATH + ".tmp"
    var file := FileAccess.open(temp_path, FileAccess.WRITE)
    if file == null:
        save_completed.emit(false, "Save failed: local storage could not be opened.")
        return false

    file.store_string(JSON.stringify(payload, "\t"))
    file.close()
    if FileAccess.file_exists(SAVE_PATH):
        var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(SAVE_PATH + ".bak"))
        if backup_error != OK:
            DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
            save_completed.emit(false, "Save failed: the previous save could not be backed up.")
            return false
    var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(SAVE_PATH))
    if rename_error != OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
        save_completed.emit(false, "Save failed: new save could not be committed.")
        return false
    save_completed.emit(true, "Game saved safely on this device.")
    return true

func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}

    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return {}

    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("version", 0)) < 1 or int(parsed.get("version", 0)) > SAVE_VERSION:
        parsed = _read_backup_save()
    if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("version", 0)) < 1 or int(parsed.get("version", 0)) > SAVE_VERSION:
        return {}
    return parsed

func _read_backup_save() -> Variant:
    var backup_path := SAVE_PATH + ".bak"
    if not FileAccess.file_exists(backup_path):
        return null
    var backup := FileAccess.open(backup_path, FileAccess.READ)
    if backup == null:
        return null
    var parsed: Variant = JSON.parse_string(backup.get_as_text())
    backup.close()
    return parsed

func _collect_civilian_state() -> Array[Dictionary]:
    var saved: Array[Dictionary] = []
    var citizens := get_tree().get_nodes_in_group("ambient_citizens")
    for actor in citizens:
        if not actor is AmbientCitizen:
            continue
        var citizen := actor as AmbientCitizen
        if bool(citizen.get_meta("waiting_for_transit", false)) or bool(citizen.get_meta("inside_transit", false)):
            continue
        var interacted := int(citizen.get_meta("player_interaction_count", 0)) > 0
        # Persist named/mission-relevant people and any generated resident the
        # player has actually interacted with. Bulk ambient crowd is regenerated.
        if citizen.has_meta("crowd_generated") and not interacted:
            continue
        saved.append(citizen.get_persistent_civilian_state())
    return saved

func _get_city_time_hours() -> float:
    var world := get_tree().get_first_node_in_group("city_world")
    if world != null:
        return float(world.get("city_time_hours"))
    return 8.0

func apply_saved_player_state(data: Dictionary, player: Node3D) -> bool:
    if player == null or not is_instance_valid(player):
        return false
    var saved_position: Variant = data.get("player_position", {})
    if not saved_position is Dictionary:
        return false
    player.global_position = Vector3(float(saved_position.get("x", player.global_position.x)), float(saved_position.get("y", player.global_position.y)), float(saved_position.get("z", player.global_position.z)))
    if player is CharacterBody3D:
        (player as CharacterBody3D).velocity = Vector3.ZERO
    return true

func apply_saved_civilians(data: Dictionary) -> void:
    var records: Variant = data.get("civilian_state", [])
    if not records is Array:
        return
    var by_identity: Dictionary = {}
    var by_name: Dictionary = {}
    for actor in get_tree().get_nodes_in_group("ambient_citizens"):
        if actor is AmbientCitizen:
            var citizen := actor as AmbientCitizen
            by_identity[citizen.get_persistent_citizen_id()] = citizen
            if not by_name.has(citizen.citizen_name):
                by_name[citizen.citizen_name] = citizen
    for record in records:
        if not record is Dictionary:
            continue
        var saved_id := str(record.get("persistent_id", ""))
        var citizen_name := str(record.get("citizen_name", ""))
        if saved_id != "" and by_identity.has(saved_id):
            (by_identity[saved_id] as AmbientCitizen).restore_persistent_civilian_state(record)
        elif by_name.has(citizen_name):
            (by_name[citizen_name] as AmbientCitizen).restore_persistent_civilian_state(record)

func apply_saved_mission(data: Dictionary) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    if data.has("mission_objective"):
        mission_state.call("update_objective", str(data["mission_objective"]))
    var saved_interactions: Variant = data.get("completed_interactions", [])
    if saved_interactions is Array:
        var completed: Array = mission_state.get("completed_interactions")
        completed.clear()
        for item in saved_interactions:
            completed.append(str(item))
    var gameplay_data: Variant = data.get("gameplay_state", {})
    if gameplay_data is Dictionary and mission_state.has_method("restore_gameplay_save_state"):
        mission_state.call("restore_gameplay_save_state", gameplay_data)
    # The player loads before the world root finishes _ready(); defer world-bound
    # restoration so the persistent clock and Batch 9 environment node exist.
    call_deferred("_restore_world_state", data.duplicate(true))
    apply_saved_civilians(data)
    var phone_data: Variant = data.get("phone_state", {})
    var phone := get_node_or_null("/root/PhoneSystem")
    if phone != null and phone_data is Dictionary and phone.has_method("restore_save_state"):
        phone.call("restore_save_state", phone_data)
    var batch10_data: Variant = data.get("batch10_state", {})
    var batch10 := get_node_or_null("/root/Batch10Gameplay")
    if batch10 != null and batch10_data is Dictionary and batch10.has_method("restore_save_state"):
        batch10.call("restore_save_state", batch10_data)
    var emergency_data: Variant = data.get("emergency_services_state", {})
    var emergency_services := get_tree().get_first_node_in_group("emergency_services")
    if emergency_services != null and emergency_data is Dictionary and emergency_services.has_method("restore_save_state"):
        emergency_services.call("restore_save_state", emergency_data)

func _get_phone_state() -> Dictionary:
    var phone := get_node_or_null("/root/PhoneSystem")
    if phone != null and phone.has_method("get_save_state"):
        return phone.call("get_save_state")
    return {}

func _get_batch10_state() -> Dictionary:
    var systems := get_node_or_null("/root/Batch10Gameplay")
    if systems != null and systems.has_method("get_save_state"):
        return systems.call("get_save_state")
    return {}

func _get_emergency_services_state() -> Dictionary:
    var services := get_tree().get_first_node_in_group("emergency_services")
    if services != null and services.has_method("get_save_state"):
        return services.call("get_save_state")
    return {}

func _get_environment_state() -> Dictionary:
    var environment := get_tree().get_first_node_in_group("environment_simulation")
    if environment != null and environment.has_method("get_save_state"):
        return environment.call("get_save_state")
    return {}

func _restore_world_state(data: Dictionary) -> void:
    var saved_hour := float(data.get("city_time_hours", 8.0))
    var world := get_tree().get_first_node_in_group("city_world")
    if world != null and world.has_method("set_city_time"):
        world.call("set_city_time", saved_hour)
    var environment := get_tree().get_first_node_in_group("environment_simulation")
    var environment_data: Variant = data.get("environment_state", {})
    if environment != null and environment_data is Dictionary and environment.has_method("restore_save_state"):
        environment.call("restore_save_state", environment_data)
