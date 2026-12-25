extends SceneTree
## Batch 7 civilian integration acceptance test.
const MainScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("BATCH 7 CIVILIAN TEST FAILED: " + message)
    quit(1)

func _run() -> void:
    var world := MainScene.instantiate()
    root.add_child(world)
    await process_frame
    await physics_frame
    await process_frame

    var player := get_first_node_in_group("player") as Node3D
    if player == null:
        _fail("Main scene did not create the player.")
        return
    if world.get_node_or_null("PopulationSimulation") == null:
        _fail("PopulationSimulation is not integrated into the main city world.")
        return

    var citizens := get_nodes_in_group("ambient_citizens")
    if citizens.size() < 100:
        _fail("Only %d active civilian actors were spawned; expected at least 100." % citizens.size())
        return

    var valid_models := 0
    var collision_ready := 0
    var interaction_ready := 0
    var rigged := 0
    var animated := 0
    var sample: AmbientCitizen
    for candidate in citizens:
        if not candidate is AmbientCitizen:
            continue
        var citizen := candidate as AmbientCitizen
        if citizen.body_visual != null and citizen.body_visual.get_child_count() > 0:
            valid_models += 1
        # Dynamic child names are not a stable contract; inspect the actual
        # direct physics children and require the intended capsule collider.
        var has_capsule_collider := false
        for child in citizen.get_children():
            if child is CollisionShape3D:
                var body_shape := (child as CollisionShape3D).shape
                if body_shape is CapsuleShape3D and not (child as CollisionShape3D).disabled:
                    has_capsule_collider = true
                    break
        if has_capsule_collider and citizen.collision_layer == 4 and citizen.collision_mask == 5:
            collision_ready += 1
        var interaction_area := citizen.get_node_or_null("CivilianInteraction") as Area3D
        if interaction_area != null and interaction_area.collision_layer == 8:
            interaction_ready += 1
        if citizen.animation_player != null:
            rigged += 1
            if not citizen.animation_player.get_animation_list().is_empty():
                animated += 1
        if sample == null:
            sample = citizen

    if valid_models < 100:
        _fail("Only %d civilians have imported visible character models." % valid_models)
        return
    if collision_ready < 100:
        _fail("Only %d civilians have physical collision shapes." % collision_ready)
        return
    if interaction_ready < 100:
        _fail("Only %d civilians expose the player interaction ray layer." % interaction_ready)
        return
    if sample == null:
        _fail("No AmbientCitizen instance was available for interaction testing.")
        return

    var mission_state := root.get_node_or_null("MissionState")
    if mission_state == null:
        mission_state = get_root().get_node_or_null("MissionState")
    if mission_state == null:
        _fail("MissionState autoload is unavailable.")
        return
    var dialogue_events: Array[Dictionary] = []
    var dialogue_signal: Signal = mission_state.get("dialogue_requested")
    dialogue_signal.connect(func(speaker: String, line: String) -> void:
        dialogue_events.append({"speaker": speaker, "line": line})
    )
    sample.global_position = player.global_position + Vector3(0.0, 0.0, -1.5)
    sample.interact(player)
    if dialogue_events.size() != 1:
        _fail("Civilian interaction did not emit exactly one dialogue event.")
        return
    if str(dialogue_events[0].get("speaker", "")) != sample.citizen_name:
        _fail("Civilian dialogue speaker identity was not preserved.")
        return
    if str(dialogue_events[0].get("line", "")).is_empty():
        _fail("Civilian dialogue returned an empty response.")
        return
    if not mission_state.call("has_interacted", "citizen:" + sample.citizen_name):
        _fail("Civilian interaction was not recorded in MissionState.")
        return

    print("BATCH 7 CIVILIAN FOUNDATION PASSED: %d civilians, %d visible imported models, %d collision bodies, %d player interaction areas, %d rigged actors, %d actors with animation clips; contextual dialogue and MissionState persistence verified." % [citizens.size(), valid_models, collision_ready, interaction_ready, rigged, animated])
    quit(0)
