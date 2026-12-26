extends SceneTree
const MainScene = preload("res://scenes/main.tscn")
const MapData = preload("res://scripts/map_data.gd")
const Transport = preload("res://scripts/transport_network.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    Engine.time_scale = 1.0
    push_error("BATCH 8 EMERGENCY TEST FAILED: " + message)
    quit(1)

func _run() -> void:
    # Keep the complete eight-unit simulation within the CI job budget while
    # preserving every physics-driven journey and scene-state transition.
    Engine.time_scale = 3.0
    var main := MainScene.instantiate()
    root.add_child(main)
    await process_frame
    await physics_frame
    var player := _find_player(main)
    if player != null:
        player.global_position = Vector3(700,60,700)
    var services := get_first_node_in_group("emergency_services")
    if services == null:
        _fail("EmergencyServices is missing from the world.")
        return
    var units: Array = services.call("get_unit_registry")
    if units.size() != 8:
        _fail("Expected exactly eight registered response units; found %d." % units.size())
        return
    var roads: Array = Transport.get_road_segments()
    var scenarios: Array[Dictionary] = []
    for unit in units:
        var service := str(unit.get("service", ""))
        var destination := _find_distant_destination_for_unit(unit, roads)
        scenarios.append({
            "unit_id": str(unit.get("id", "")),
            "service": service,
            "location": destination.get("location", Vector3.ZERO),
            "route_distance": float(destination.get("distance", 0.0)),
            "destination_error": "" if not destination.is_empty() else "no connected road destination 55–140m from station"
        })
    var institutional_staff := get_nodes_in_group("institutional_staff")
    if institutional_staff.size() < 10:
        _fail("Only %d institutional staff were spawned; expected police, military, government, fire and medical coverage." % institutional_staff.size())
        return
    var staff_roles := {}
    for staff in institutional_staff:
        if not staff is AmbientCitizen:
            continue
        var role := str(staff.get_meta("institutional_role", ""))
        staff_roles[role] = int(staff_roles.get(role, 0)) + 1
        if staff.get_node_or_null("CitizenAppearance/InstitutionalRoleMarking") == null:
            _fail("Institutional staff member %s is missing its role identification marking." % str(staff.get("citizen_name")))
            return
        if str(staff.get_meta("institutional_model_path", "")).is_empty():
            _fail("Institutional staff member %s has no imported source model record." % str(staff.get("citizen_name")))
            return
    for required_role in ["police", "military", "government", "fire", "medical"]:
        if int(staff_roles.get(required_role, 0)) < 1:
            _fail("No spawned staff member covers the %s service." % required_role)
            return

    var police_patrols := get_nodes_in_group("police_patrol_vehicles")
    var military_patrols := get_nodes_in_group("military_patrol_vehicles")
    if police_patrols.is_empty() or military_patrols.is_empty():
        _fail("Operational police and military road patrols must both be active.")
        return
    for patrol in police_patrols + military_patrols:
        if not bool(patrol.get("using_external_model")) or patrol.get("route_points").size() < 2 or float(patrol.get("cruise_speed")) <= 0.0:
            _fail("A police or military patrol is missing its imported vehicle or active road route.")
            return

    var passed_units: Array[String] = []
    var failed_units: Array[String] = []
    for scenario in scenarios:
        var unit_id := str(scenario["unit_id"])
        var service := str(scenario["service"])
        if not str(scenario.get("destination_error", "")).is_empty():
            var destination_failure := "%s: %s" % [unit_id, str(scenario["destination_error"])]
            failed_units.append(destination_failure)
            print("BATCH 8 VEHICLE FAIL: " + destination_failure)
            continue
        var target: Vector3 = scenario["location"]
        var result: Dictionary = services.call("create_incident", service, target, "Batch 8 all-unit road journey acceptance", unit_id)
        if not bool(result.get("ok", false)) or str(result.get("unit_id", "")) != unit_id:
            failed_units.append("%s: dispatch failed (%s)" % [unit_id, str(result)])
            print("BATCH 8 VEHICLE FAIL: %s dispatch: %s" % [unit_id, str(result)])
            continue
        var incident_id := str(result.get("incident_id", ""))
        var incident: Dictionary = services.call("get_incident", incident_id)
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id", 0))) as Node3D
        if not is_instance_valid(vehicle) or not bool(vehicle.get("is_emergency_vehicle")) or not bool(vehicle.get("using_external_model")):
            failed_units.append("%s: imported response vehicle missing" % unit_id)
            print("BATCH 8 VEHICLE FAIL: %s imported vehicle missing" % unit_id)
            services.call("cancel_incident", incident_id)
            continue
        var start := vehicle.global_position
        if unit_id.contains("airport"):
            var airport_district_loaded := false
            for chunk in get_nodes_in_group("world_district_chunks"):
                var district_data: Dictionary = chunk.get("district_data")
                if str(district_data.get("id", "")) == "airport_aviation":
                    airport_district_loaded = true
                    break
            if not airport_district_loaded:
                failed_units.append("%s: airport departure collision district not loaded" % unit_id)
                print("BATCH 8 VEHICLE FAIL: %s airport departure district not loaded" % unit_id)
                services.call("cancel_incident", incident_id)
                continue
        var arrived := false
        for frame in range(1200):
            await physics_frame
            incident = services.call("get_incident", incident_id)
            if str(incident.get("status", "")) == "on_scene":
                arrived = true
                break
            if str(incident.get("status", "")) in ["route_error", "unit_unavailable"]:
                break
        if not arrived:
            var route_points: Array = vehicle.get("route_points")
            var next_waypoint: Variant = route_points[int(vehicle.get("route_index"))] if int(vehicle.get("route_index")) >= 0 and int(vehicle.get("route_index")) < route_points.size() else Vector3.ZERO
            var reason := "status=%s position=%s waypoint=%d next=%s speed=%.2f blocked_timer=%.2f blocker=%s blocker_groups=%s normal=%s blocker_position=%s collision_point=%s sensor_hit=%s" % [str(incident.get("status", "")), str(vehicle.global_position), int(vehicle.get("route_index")), str(next_waypoint), float(vehicle.get("current_speed")), float(vehicle.get("blocked_timer")), str(vehicle.get("last_blocker_name")), str(vehicle.get("last_blocker_groups")), str(vehicle.get("last_blocker_normal")), str(vehicle.get("last_blocker_position")), str(vehicle.get("last_collision_point")), str(vehicle.get("forward_sensor") != null and (vehicle.get("forward_sensor") as RayCast3D).is_colliding())]
            failed_units.append("%s: failed to reach scene (%s)" % [unit_id, reason])
            print("BATCH 8 VEHICLE FAIL: %s road journey %s" % [unit_id, reason])
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        var moved := start.distance_to(vehicle.global_position)
        var scene_error := vehicle.global_position.distance_to(target)
        if moved < 25.0 or scene_error > 2.5 or not bool(vehicle.get("route_completed")):
            failed_units.append("%s: invalid scene arrival (moved %.1fm, target error %.1fm)" % [unit_id, moved, scene_error])
            print("BATCH 8 VEHICLE FAIL: %s invalid arrival moved=%.1f target_error=%.1f" % [unit_id, moved, scene_error])
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        for stationary_frame in range(30):
            await physics_frame
        if vehicle.global_position.distance_to(target) > 2.5 or float(vehicle.get("current_speed")) > 0.05:
            failed_units.append("%s: did not stop at scene" % unit_id)
            print("BATCH 8 VEHICLE FAIL: %s did not stop at scene" % unit_id)
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        for frame in range(360):
            await physics_frame
            incident = services.call("get_incident", incident_id)
            if bool(incident.get("scene_action_complete", false)):
                break
        if not bool(incident.get("scene_action_complete", false)) or str(incident.get("status", "")) != "working":
            failed_units.append("%s: scene task did not complete" % unit_id)
            print("BATCH 8 VEHICLE FAIL: %s scene task incomplete" % unit_id)
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        if not bool(services.call("resolve_incident", incident_id)):
            failed_units.append("%s: incident could not be resolved" % unit_id)
            print("BATCH 8 VEHICLE FAIL: %s incident resolution failed" % unit_id)
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        var hospital := Vector3(-425.0, 0.0, -105.0) # Signed, road-connected hospital ambulance transfer bay.
        var unit_base := Vector3.ZERO
        for unit_state in services.call("get_unit_registry"):
            if str(unit_state.get("id", "")) == unit_id:
                unit_base = unit_state.get("base_position", Vector3.ZERO)
                break
        var scene_to_hospital: Dictionary = MapData.find_route(target, hospital, roads)
        var hospital_to_base: Dictionary = MapData.find_route(hospital, unit_base, roads)
        var scene_hospital_distance := float(scene_to_hospital.get("distance_m", 0.0)) if bool(scene_to_hospital.get("ok", false)) else 0.0
        var hospital_base_distance := float(hospital_to_base.get("distance_m", 0.0)) if bool(hospital_to_base.get("ok", false)) else 0.0
        # Include both ambulance legs. The previous budget counted only the
        # hospital-to-base leg and could expire before the patient reached hospital.
        var transfer_distance := scene_hospital_distance + hospital_base_distance
        var physics_step := Engine.time_scale / float(Engine.physics_ticks_per_second)
        var estimated_travel_frames := transfer_distance / maxf(8.0 * physics_step, 0.1)
        var return_budget := clampi(int(ceil(estimated_travel_frames * 1.8)) + 360, 900, 16000)
        print("BATCH 8 RETURN CHECK: %s scene-hospital=%.1fm hospital-base=%.1fm simulated-frame-budget=%d physics-step=%.3f time-scale=%.1f" % [unit_id, scene_hospital_distance, hospital_base_distance, return_budget, physics_step, Engine.time_scale])
        var returned := false
        for frame in range(return_budget):
            await physics_frame
            for unit_state in services.call("get_unit_registry"):
                if str(unit_state.get("id", "")) == unit_id and str(unit_state.get("status", "")) == "available":
                    returned = true
                    break
            if returned:
                break
        if not returned:
            var final_incident: Dictionary = services.call("get_incident", incident_id)
            var final_unit: Dictionary = {}
            for unit_state in services.call("get_unit_registry"):
                if str(unit_state.get("id", "")) == unit_id:
                    final_unit = unit_state
                    break
            var final_vehicle := instance_from_id(int(final_incident.get("vehicle_instance_id", 0))) as Node3D
            var return_diagnostic := "incident=%s unit=%s vehicle_valid=%s position=%s waypoint=%d speed=%.2f route_completed=%s blocker=%s blocked_timer=%.2f" % [str(final_incident.get("status", "")), str(final_unit.get("status", "")), str(is_instance_valid(final_vehicle)), str(final_vehicle.global_position) if is_instance_valid(final_vehicle) else "freed", int(final_vehicle.get("route_index")) if is_instance_valid(final_vehicle) else -1, float(final_vehicle.get("current_speed")) if is_instance_valid(final_vehicle) else 0.0, str(final_vehicle.get("route_completed")) if is_instance_valid(final_vehicle) else "n/a", str(final_vehicle.get("last_blocker_name")) if is_instance_valid(final_vehicle) else "n/a", float(final_vehicle.get("blocked_timer")) if is_instance_valid(final_vehicle) else 0.0]
            failed_units.append("%s: did not complete hospital transfer/return (%s)" % [unit_id, return_diagnostic])
            print("BATCH 8 VEHICLE FAIL: %s hospital/return: %s" % [unit_id, return_diagnostic])
            services.call("cancel_incident", incident_id)
            await physics_frame
            continue
        var completed_incident: Dictionary = services.call("get_incident", incident_id)
        var returned_value: Variant = completed_incident.get("returned_position", null)
        if not returned_value is Vector3:
            failed_units.append("%s: return journey did not record a physical base arrival" % unit_id)
            print("BATCH 8 VEHICLE FAIL: %s return position was not recorded" % unit_id)
            continue
        var returned_position: Vector3 = returned_value
        if returned_position.distance_to(unit_base) > 4.0 or not bool(completed_incident.get("returned_to_base", false)):
            failed_units.append("%s: returned outside its station bay (error %.1fm)" % [unit_id, returned_position.distance_to(unit_base)])
            print("BATCH 8 VEHICLE FAIL: %s returned outside base bay at %s (error %.1fm)" % [unit_id, str(returned_position), returned_position.distance_to(unit_base)])
            continue
        if service == "medical":
            var hospital_arrival_value: Variant = completed_incident.get("hospital_arrival_position", null)
            if not hospital_arrival_value is Vector3:
                failed_units.append("%s: patient delivery position was not recorded" % unit_id)
                print("BATCH 8 VEHICLE FAIL: %s patient delivery position missing" % unit_id)
                continue
            var hospital_arrival: Vector3 = hospital_arrival_value
            if str(completed_incident.get("patient_status", "")) != "delivered_to_hospital" or hospital_arrival.distance_to(hospital) > 2.5:
                failed_units.append("%s: ambulance did not physically reach the signed hospital transfer bay" % unit_id)
                print("BATCH 8 VEHICLE FAIL: %s hospital bay error=%.1fm patient_status=%s" % [unit_id, hospital_arrival.distance_to(hospital), str(completed_incident.get("patient_status", ""))])
                continue
        passed_units.append(unit_id)
        print("BATCH 8 VEHICLE PASS: %s (%s) travelled %.1fm, completed scene work%s and returned to base (%.1fm accuracy)." % [unit_id, service, moved, ", delivered patient to hospital" if service == "medical" else "", returned_position.distance_to(unit_base)])

    print("BATCH 8 ALL-UNIT VEHICLE SUMMARY: %d/%d passed; %d failed." % [passed_units.size(), scenarios.size(), failed_units.size()])
    for unit_id in passed_units:
        print("BATCH 8 VEHICLE RESULT: PASS %s" % unit_id)
    for failure in failed_units:
        print("BATCH 8 VEHICLE RESULT: FAIL %s" % failure)
    if not failed_units.is_empty():
        var failure_summary := ""
        for failure in failed_units:
            if not failure_summary.is_empty():
                failure_summary += "; "
            failure_summary += failure
        _fail("All-unit vehicle acceptance found %d failure(s): %s" % [failed_units.size(), failure_summary])
        return

    var checkpoint := _find_checkpoint(main)
    if checkpoint == null or player == null:
        _fail("Defence checkpoint or player is missing.")
        return
    var gate: Node3D = checkpoint.get("gate_pivot")
    if gate == null:
        _fail("Defence checkpoint has no physical swing gate.")
        return
    player.global_position = checkpoint.global_position
    var angle := float(gate.rotation.y)
    checkpoint.call("interact", player)
    await create_timer(0.9).timeout
    if not bool(checkpoint.get("is_open")) or absf(gate.rotation.y - angle) < 0.5:
        _fail("Checkpoint did not open its physical gate.")
        return
    print("BATCH 8 SECURITY ACCEPTANCE PASSED.")
    print("BATCH 8 EMERGENCY ACCEPTANCE PASSED: all eight registered police, fire and medical units completed road travel, scene tasks and station/hospital return.")
    Engine.time_scale = 1.0
    quit(0)

func _find_distant_destination_for_unit(unit: Dictionary, roads: Array) -> Dictionary:
    var base: Vector3 = unit.get("base_position", Vector3.ZERO)
    var best: Dictionary = {}
    var best_distance := INF
    for road in roads:
        for point_value in [road.get("from", Vector3.ZERO), road.get("to", Vector3.ZERO)]:
            if not point_value is Vector3:
                continue
            var point: Vector3 = point_value
            var separation := Vector2(point.x - base.x, point.z - base.z).length()
            if separation < 45.0 or separation > 140.0:
                continue
            var route: Dictionary = MapData.find_route(base, point, roads)
            if not bool(route.get("ok", false)):
                continue
            var distance := float(route.get("distance_m", 0.0))
            if distance >= 55.0 and distance <= 140.0 and distance < best_distance:
                best_distance = distance
                best = {"location": point, "distance": distance}
    return best

func _find_checkpoint(root_node: Node) -> Area3D:
    for node in root_node.find_children("*", "Area3D", true, false):
        if node.name == "DefenceCampusCheckpointInteraction":
            return node as Area3D
    return null

func _find_player(root_node: Node) -> Node3D:
    for node in root_node.get_tree().get_nodes_in_group("player"):
        if node is Node3D:
            return node as Node3D
    return null
