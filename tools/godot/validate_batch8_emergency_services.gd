extends SceneTree
const MainScene = preload("res://scenes/main.tscn")
const MapData = preload("res://scripts/map_data.gd")
const Transport = preload("res://scripts/transport_network.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("BATCH 8 EMERGENCY TEST FAILED: " + message)
    quit(1)

func _run() -> void:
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
    if units.size() < 8:
        _fail("Expected at least eight police, fire and medical units.")
        return
    var roads: Array = Transport.get_road_segments()
    var scenarios: Array = []
    for service in ["police","fire","medical"]:
        var candidate := _find_distant_destination(units,service,roads)
        if candidate.is_empty():
            _fail("No connected road destination at least 55m from a %s station." % service)
            return
        scenarios.append({"type":service,"location":candidate["location"],"unit_id":candidate["unit_id"]})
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

    for scenario in scenarios:
        var service := str(scenario["type"])
        var target: Vector3 = scenario["location"]
        var result: Dictionary = services.call("create_incident",service,target,"Batch 8 physical journey test")
        if not bool(result.get("ok",false)) or str(result.get("unit_id","")) != str(scenario["unit_id"]):
            _fail("%s dispatch failed or selected an unexpected station: %s" % [service,str(result)])
            return
        var incident_id := str(result.get("incident_id",""))
        var incident: Dictionary = services.call("get_incident",incident_id)
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id",0))) as Node3D
        if not is_instance_valid(vehicle) or not bool(vehicle.get("is_emergency_vehicle")) or not bool(vehicle.get("using_external_model")):
            _fail("%s response did not create its imported emergency traffic vehicle." % service)
            return
        var start := vehicle.global_position
        if service == "medical" and str(result.get("unit_id", "")).contains("airport"):
            var airport_district_loaded := false
            for chunk in get_nodes_in_group("world_district_chunks"):
                var district_data: Dictionary = chunk.get("district_data")
                if str(district_data.get("id", "")) == "airport_aviation":
                    airport_district_loaded = true
                    break
            if not airport_district_loaded:
                _fail("Airport ambulance was dispatched without loading its departure district collision.")
                return
        var arrived := false
        for frame in range(1800):
            await physics_frame
            incident = services.call("get_incident",incident_id)
            if str(incident.get("status","")) == "on_scene":
                arrived = true
                break
            if str(incident.get("status","")) in ["route_error","unit_unavailable"]:
                break
        if not arrived:
            _fail("%s vehicle did not complete its road journey: status=%s position=%s waypoint=%d" % [service,str(incident.get("status","")),str(vehicle.global_position),int(vehicle.get("route_index"))])
            return
        var moved := start.distance_to(vehicle.global_position)
        if moved < 25.0 or vehicle.global_position.distance_to(target) > 2.5 or not bool(vehicle.get("route_completed")):
            _fail("%s arrived without completing physical travel: moved %.1fm, target error %.1fm." % [service,moved,vehicle.global_position.distance_to(target)])
            return
        for stationary_frame in range(60):
            await physics_frame
        if vehicle.global_position.distance_to(target) > 2.5 or float(vehicle.get("current_speed")) > 0.05:
            _fail("%s response vehicle did not remain stopped at the incident scene." % service)
            return
        for frame in range(420):
            await physics_frame
            incident = services.call("get_incident",incident_id)
            if bool(incident.get("scene_action_complete",false)):
                break
        if not bool(incident.get("scene_action_complete",false)) or str(incident.get("status","")) != "working":
            _fail("%s crew did not complete its scene task." % service)
            return
        if not bool(services.call("resolve_incident",incident_id)):
            _fail("%s incident could not be resolved." % service)
            return
        var returned := false
        for frame in range(2400):
            await physics_frame
            for unit in services.call("get_unit_registry"):
                if str(unit.get("id","")) == str(result.get("unit_id","")) and str(unit.get("status","")) == "available":
                    returned = true
                    break
            if returned:
                break
        if not returned:
            _fail("%s assigned unit failed to return to its own station." % service)
            return
        print("BATCH 8 RESPONSE ACCEPTED: %s drove %.1fm, completed scene work and returned to base." % [service,moved])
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
    checkpoint.call("interact",player)
    await create_timer(0.9).timeout
    if not bool(checkpoint.get("is_open")) or absf(gate.rotation.y-angle) < 0.5:
        _fail("Checkpoint did not open its physical gate.")
        return
    print("BATCH 8 SECURITY ACCEPTANCE PASSED.")
    print("BATCH 8 EMERGENCY ACCEPTANCE PASSED: police, fire and medical journeys, scene tasks and station returns verified.")
    quit(0)

func _find_distant_destination(units: Array, service: String, roads: Array) -> Dictionary:
    var best: Dictionary = {}
    var best_distance := INF
    for road in roads:
        for point in [road.get("from",Vector3.ZERO),road.get("to",Vector3.ZERO)]:
            var selected := ""
            var base := Vector3.ZERO
            var separation := INF
            for unit in units:
                if str(unit.get("service","")) != service or str(unit.get("status","")) != "available":
                    continue
                var candidate_base: Vector3 = unit.get("base_position",Vector3.ZERO)
                var gap := candidate_base.distance_to(point)
                if gap < separation:
                    separation = gap
                    base = candidate_base
                    selected = str(unit.get("id",""))
            if selected.is_empty() or separation < 55.0 or separation > 320.0:
                continue
            var route: Dictionary = MapData.find_route(base,point,roads)
            if bool(route.get("ok",false)):
                var distance := float(route.get("distance_m",0.0))
                if distance >= 55.0 and distance < best_distance:
                    best_distance = distance
                    best = {"location":point,"unit_id":selected}
    return best

func _find_checkpoint(root_node: Node) -> Area3D:
    for node in root_node.find_children("*","Area3D",true,false):
        if node.name == "DefenceCampusCheckpointInteraction":
            return node as Area3D
    return null

func _find_player(root_node: Node) -> Node3D:
    for node in root_node.get_tree().get_nodes_in_group("player"):
        if node is Node3D:
            return node as Node3D
    return null
