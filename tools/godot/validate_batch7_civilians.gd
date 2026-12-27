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
    var nearby_count := 0
    var collision_ready_nearby := 0
    var interaction_ready_nearby := 0
    var rigged := 0
    var animated := 0
    var sample: AmbientCitizen
    for candidate in citizens:
        if not candidate is AmbientCitizen:
            continue
        var citizen := candidate as AmbientCitizen
        if citizen.body_visual != null and citizen.body_visual.get_child_count() > 0:
            valid_models += 1
        var distance_to_player := citizen.global_position.distance_to(player.global_position)
        var is_nearby := distance_to_player <= 65.0
        if is_nearby:
            nearby_count += 1
        # Crowd LOD intentionally disables distant colliders. Validate active
        # physics only for actors inside the simulation radius, not every
        # spawned resident in the whole streamed city.
        var has_capsule_collider := false
        for child in citizen.get_children():
            if child is CollisionShape3D:
                var body_shape := (child as CollisionShape3D).shape
                if body_shape is CapsuleShape3D and not (child as CollisionShape3D).disabled:
                    has_capsule_collider = true
                    break
        if is_nearby and has_capsule_collider and citizen.collision_layer == 4 and citizen.collision_mask == 5:
            collision_ready_nearby += 1
        var interaction_area := citizen.get_node_or_null("CivilianInteraction") as Area3D
        if is_nearby and distance_to_player <= 12.0 and interaction_area != null and interaction_area.collision_layer == 8:
            interaction_ready_nearby += 1
        if citizen.animation_player != null:
            rigged += 1
            if not citizen.animation_player.get_animation_list().is_empty():
                animated += 1
        if sample == null:
            sample = citizen

    if valid_models < 100:
        _fail("Only %d civilians have imported visible character models." % valid_models)
        return
    if nearby_count < 1 or collision_ready_nearby != nearby_count:
        _fail("Nearby civilian physics LOD is inconsistent: %d nearby actors, %d with active capsule collision." % [nearby_count, collision_ready_nearby])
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
    sample.set_crowd_lod(1.5)
    var sample_interaction_area := sample.get_node_or_null("CivilianInteraction") as Area3D
    if sample_interaction_area == null or sample_interaction_area.collision_layer != 8:
        _fail("A nearby civilian did not enable its player interaction ray layer.")
        return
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

    var navigation := world.get_node_or_null("PedestrianNavigation")
    if navigation == null or navigation.get("graph") == null:
        _fail("PedestrianNavigation graph is not integrated.")
        return
    var sidewalk_edges := int(navigation.get_meta("sidewalk_edges", 0))
    var crossing_edges := int(navigation.get_meta("crossing_edges", 0))
    if sidewalk_edges < 100 or crossing_edges < 100:
        _fail("Pedestrian route graph is incomplete: %d sidewalk edges, %d crossing edges." % [sidewalk_edges, crossing_edges])
        return
    var crossing_markings := get_nodes_in_group("pedestrian_crossing_markings")
    if crossing_markings.size() < 2:
        _fail("CBD zebra crossing MultiMeshes are missing.")
        return
    var bus_count := 0
    for traffic_actor in get_nodes_in_group("ambient_traffic"):
        if bool(traffic_actor.get_meta("is_bus", false)) and str(traffic_actor.get_meta("bus_stop_id", "")) != "":
            bus_count += 1
    if bus_count < 1:
        _fail("No ambient city bus is routed through a registered passenger stop.")
        return
    var route_result: Dictionary = navigation.call("validate_route", Vector3(-49.0, 0.0, -49.0), Vector3(49.0, 0.0, 49.0))
    if not bool(route_result.get("ok", false)) or int(route_result.get("waypoints", 0)) < 4 or int(route_result.get("crossings", 0)) < 1:
        _fail("CBD sidewalk route did not use connected sidewalk and crossing waypoints: " + str(route_result))
        return

    sample.set_city_hour(23.0)
    if sample.routine_state != "home":
        _fail("Civilian night schedule did not switch to home.")
        return
    sample.set_city_hour(12.0)
    if sample.routine_state != "working" or sample.pedestrian_route.size() < 2:
        _fail("Civilian work schedule did not produce a pedestrian route.")
        return
    # The social-dialogue helper only reads the other citizen's occupation.
    # Duplicating a live imported GLB-backed citizen also duplicates its full
    # scene subtree and can race with streamed child cleanup in headless tests.
    # Use a lightweight, detached actor instead; no visual subtree is needed.
    var partner := AmbientCitizen.new()
    partner.citizen_name = sample.citizen_name + "_SocialTest"
    partner.occupation = "Taxi operator"
    var contextual_lines: Array[String] = sample._social_dialogue_for_partner(partner)
    if contextual_lines.is_empty():
        _fail("Occupation-aware social dialogue returned no lines.")
        return
    partner.free()

    var hazard := Node3D.new()
    hazard.name = "Batch7HazardVehicle"
    hazard.add_to_group("ai_traffic_vehicles")
    # Add the Node3D to the tree before assigning its world-space transform.
    world.add_child(hazard)
    hazard.global_position = sample.global_position + Vector3(1.0, 0.0, 0.0)
    var avoidance: Vector3 = sample._nearby_hazard_direction()
    if avoidance.length_squared() < 0.01:
        _fail("Civilian did not detect a nearby traffic hazard.")
        return
    hazard.queue_free()

    var doors := get_nodes_in_group("core_building_doors")
    var entrance: Node3D
    var exit_door: Node3D
    for candidate in doors:
        if candidate is Node3D and not bool(candidate.get("inside_door")):
            entrance = candidate as Node3D
            break
    if entrance == null:
        _fail("No core building entrance is available for civilian entry testing.")
        return
    for candidate in doors:
        if candidate is Node3D and bool(candidate.get("inside_door")) and str(candidate.get("building_name")) == str(entrance.get("building_name")):
            exit_door = candidate as Node3D
            break
    if exit_door == null:
        _fail("The selected building has no paired civilian exit.")
        return
    entrance.call("enter_civilian", sample)
    if not sample.inside_building or not bool(sample.get_meta("inside_building", false)) or sample.global_position.distance_to(entrance.get("inside_position")) > 0.2:
        _fail("Civilian did not enter the paired building interior.")
        return
    exit_door.call("exit_civilian", sample)
    if sample.inside_building or bool(sample.get_meta("inside_building", true)) or sample.global_position.distance_to(exit_door.get("outside_position")) > 0.2:
        _fail("Civilian did not return through the building exit.")
        return

    var transit_manager := world.get_node_or_null("TransitPassengerManager")
    if transit_manager == null:
        _fail("TransitPassengerManager is not integrated.")
        return
    await process_frame
    await physics_frame
    var stop_records: Dictionary = transit_manager.get("stop_records")
    if stop_records.is_empty():
        _fail("No registered passenger stops were loaded.")
        return
    var stop_ids: Array = stop_records.keys()
    var test_bus := CharacterBody3D.new()
    test_bus.set_script(load("res://scripts/ambient_traffic_vehicle.gd"))
    test_bus.set("is_bus", true)
    test_bus.set("bus_stop_id", str(stop_ids[0]))
    test_bus.set_physics_process(false)
    world.add_child(test_bus)
    transit_manager.call("handle_bus_stop", test_bus)
    var boarded := int(transit_manager.get("boarding_count"))
    if boarded < 1:
        _fail("No waiting civilian boarded the bus at a registered stop.")
        return
    test_bus.set("bus_stop_id", str(stop_ids[1] if stop_ids.size() > 1 else stop_ids[0]))
    transit_manager.call("handle_bus_stop", test_bus)
    var disembarked := int(transit_manager.get("disembarking_count"))
    if disembarked < 1:
        _fail("Bus passengers did not disembark at the next serviced stop.")
        return
    test_bus.queue_free()

    var crowd_manager := world.get_node_or_null("CrowdPerformanceManager")
    if crowd_manager == null:
        _fail("CrowdPerformanceManager is not integrated.")
        return
    crowd_manager.call("_refresh_crowd")
    if int(crowd_manager.get("active_count")) >= citizens.size():
        _fail("Crowd LOD did not reduce the number of active physics actors.")
        return

    var save_manager := root.get_node_or_null("SaveManager")
    if save_manager == null:
        _fail("SaveManager autoload is unavailable.")
        return
    if not bool(save_manager.call("save_game", player)):
        _fail("SaveManager could not write the civilian persistence snapshot.")
        return
    var saved_data: Dictionary = save_manager.call("load_game")
    var saved_civilians: Variant = saved_data.get("civilian_state", [])
    if not saved_civilians is Array or saved_civilians.is_empty():
        _fail("Save snapshot did not contain important civilian identities and schedules.")
        return
    var original_position := sample.global_position
    sample.global_position += Vector3(9.0, 0.0, 0.0)
    save_manager.call("apply_saved_civilians", saved_data)
    if sample.global_position.distance_to(original_position) > 0.25:
        _fail("Civilian position and identity state did not restore from save.")
        return

    print("BATCH 7 CIVILIAN SYSTEMS PASSED: %d civilians, %d visible imported models, %d nearby collision bodies, %d nearby interaction areas, %d rigged actors, %d animated actors; %d sidewalk edges, %d marked-crossing edges; schedules, contextual social dialogue, traffic hazard response, paired building entry/exit, bus boarding/disembarking, crowd LOD and civilian save/load verified." % [citizens.size(), valid_models, collision_ready_nearby, interaction_ready_nearby, rigged, animated, sidewalk_edges, crossing_edges])
    quit(0)
