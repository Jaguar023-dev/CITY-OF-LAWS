extends SceneTree
## Batch 6 aviation integration and runtime smoke acceptance.
const MainScene = preload("res://scenes/main.tscn")
const Catalog = preload("res://scripts/aircraft_catalog.gd")
const MapData = preload("res://scripts/map_data.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := MainScene.instantiate()
    root.add_child(scene)
    var player_for_stream := scene.get_node_or_null("Player") as Node3D
    if player_for_stream != null:
        player_for_stream.global_position = Vector3(640.0, 1.0, -320.0)
    for _frame in range(60):
        await physics_frame
    var airport := scene.get_node_or_null("MwangazaInternationalAirport")
    if airport == null or not airport.has_method("get_airport_status"):
        _fail("Integrated airport system was not created by the main world.")
        return
    var status: Dictionary = airport.call("get_airport_status")
    if not bool(status.get("active", false)):
        _fail("Airport did not activate when the player entered its streaming radius.")
        return
    if int(status.get("ground_support_count", 0)) < 6:
        _fail("Airport ground-support fleet did not spawn.")
        return
    var ground_vehicles := get_nodes_in_group("airport_ground_vehicles")
    if ground_vehicles.size() < 6:
        _fail("Airport ground-support vehicles are not registered as active traffic.")
        return
    var ground_vehicle_starts: Dictionary = {}
    for ground_vehicle in ground_vehicles:
        ground_vehicle_starts[ground_vehicle.get_instance_id()] = ground_vehicle.global_position
        if ground_vehicle.global_position.z < -410.0:
            _fail("Ground-support vehicle spawned inside the active runway exclusion zone.")
            return
    if not bool(airport.call("request_runway_clearance", "ATC-TEST-01", "departure")):
        _fail("ATC did not grant an available runway clearance.")
        return
    if bool(airport.call("request_runway_clearance", "ATC-TEST-02", "arrival")):
        _fail("ATC granted conflicting runway occupancy.")
        return
    if not bool(airport.call("release_runway", "ATC-TEST-01")):
        _fail("ATC could not release its runway reservation.")
        return
    if not bool(airport.call("request_runway_clearance", "ATC-TEST-02", "arrival")):
        _fail("ATC did not sequence the next aircraft after runway release.")
        return
    airport.call("release_runway", "ATC-TEST-02")
    if int(status.get("aircraft_count", 0)) < 9:
        _fail("Airport fleet did not spawn the expected parked aircraft.")
        return
    if int(status.get("player_aircraft", 0)) < 9:
        _fail("Airport did not provide at least three cockpit-accessible aircraft.")
        return

    var ids := Catalog.get_profile_ids()
    if ids.size() < 10:
        _fail("Aircraft catalog does not cover the planned aircraft classes.")
        return
    for profile_id in ids:
        var profile := Catalog.get_profile(profile_id)
        var asset_path := str(profile.get("asset", ""))
        if asset_path == "" or not ResourceLoader.exists(asset_path):
            _fail("Aircraft model missing from repository: " + profile_id + " " + asset_path)
            return
        if not FileAccess.file_exists(asset_path + ".import"):
            _fail("Aircraft import sidecar missing: " + asset_path)
            return
        var lod_asset := str(profile.get("lod_asset", ""))
        if not lod_asset.is_empty():
            if not ResourceLoader.exists(lod_asset) or not FileAccess.file_exists(lod_asset + ".import"):
                _fail("Aircraft LOD asset or import sidecar missing: " + profile_id)
                return
        var packed := load(asset_path) as PackedScene
        if packed == null:
            _fail("Aircraft model did not import as PackedScene: " + profile_id)
            return
        var model := packed.instantiate() as Node3D
        if model == null:
            _fail("Aircraft model root is not Node3D: " + profile_id)
            return
        var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
        if bounds.size.length() < 0.1:
            _fail("Aircraft model has invalid geometry bounds: " + profile_id)
            model.free()
            return
        model.free()

    for _frame in range(90):
        await physics_frame
    var moving_ground_vehicle := false
    for ground_vehicle in ground_vehicles:
        var start_position: Vector3 = ground_vehicle_starts[ground_vehicle.get_instance_id()]
        if ground_vehicle.global_position.distance_to(start_position) > 0.25:
            moving_ground_vehicle = true
        if ground_vehicle.global_position.z < -410.0:
            _fail("Ground-support AI entered the runway exclusion zone.")
            return
    if not moving_ground_vehicle:
        _fail("Airport ground-support traffic did not follow its apron routes.")
        return

    var terminal_portal: Area3D = null
    for portal_node in get_nodes_in_group("building_interactables"):
        if str(portal_node.name).contains("MwangazaInternationalAirportTerminal"):
            terminal_portal = portal_node as Area3D
            break
    if terminal_portal == null:
        _fail("Enterable airport passenger terminal portal was not streamed into the world.")
        return
    terminal_portal.call("interact", player_for_stream)
    var terminal_interior: Node3D = terminal_portal.get("interior_root")
    if terminal_interior == null or not terminal_interior.visible:
        _fail("Airport terminal interior did not open.")
        return
    var terminal_rooms: Array = terminal_interior.get_meta("room_names", [])
    if not terminal_rooms.has("Immigration") or not terminal_rooms.has("Baggage Reclaim"):
        _fail("Airport terminal is missing immigration or baggage-reclaim areas.")
        return
    var immigration_point := terminal_interior.get_node_or_null("AirportService_Immigration") as Area3D
    if immigration_point == null:
        _fail("Airport immigration interaction point is missing.")
        return
    immigration_point.call("interact", player_for_stream)
    if int(immigration_point.get("interaction_count")) != 1:
        _fail("Airport immigration interaction did not persist an interaction.")
        return
    terminal_portal.call("interact", player_for_stream)

    var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
    if not _ray_hits_group(space, Vector3(620.0, 5.0, -440.0), "airport_runway"):
        _fail("Runway collision is missing at the registered runway centre.")
        return
    if not _ray_hits_group(space, Vector3(620.0, 5.0, -395.0), "airport_taxiway"):
        _fail("Taxiway collision is missing at Taxiway Bravo.")
        return
    if not _ray_hits_group(space, Vector3(640.0, 5.0, -350.0), "airport_apron"):
        _fail("Passenger apron collision is missing.")
        return
    if not _ray_hits_group(space, Vector3(748.0, 5.0, -290.0), "airport_helipad"):
        _fail("Airport helipad collision is missing.")
        return

    var map := MapData.build()
    var runway_found := false
    var helipad_found := false
    for marker in map.get("landmarks", []):
        if str(marker.get("id", "")) == "mwangaza_airport_runway":
            runway_found = true
        if str(marker.get("id", "")) == "mwangaza_airport_helipad":
            helipad_found = true
    if not runway_found or not helipad_found:
        _fail("Airport runway or helicopter pad is missing from Batch 3 map data.")
        return
    var runway_route_found := false
    for road in map.get("roads", []):
        if str(road.get("id", "")) == "airport_runway_09_27":
            runway_route_found = true
    if not runway_route_found:
        _fail("Runway geometry is not rendered through the shared world map road data.")
        return

    var player := scene.get_node_or_null("Player") as Node3D
    var fighter: Node3D = null
    var patrol_aircraft: Node3D = null
    var helicopter: Node3D = null
    var military_helicopter: Node3D = null
    var military_cargo: Node3D = null
    for aircraft in get_nodes_in_group("playable_aircraft"):
        match str(aircraft.get("profile_id")):
            "modern_fighter":
                fighter = aircraft as Node3D
            "maritime_patrol":
                patrol_aircraft = aircraft as Node3D
            "light_helicopter":
                helicopter = aircraft as Node3D
            "military_transport_helicopter":
                military_helicopter = aircraft as Node3D
            "military_cargo":
                military_cargo = aircraft as Node3D
    if fighter == null or patrol_aircraft == null or helicopter == null or military_helicopter == null or military_cargo == null:
        _fail("Dedicated fighter, maritime patrol aircraft or playable helicopter is missing.")
        return
    var fighter_caps: Dictionary = fighter.call("get_asset_capabilities")
    var patrol_caps: Dictionary = patrol_aircraft.call("get_asset_capabilities")
    var helicopter_caps: Dictionary = helicopter.call("get_asset_capabilities")
    var military_helicopter_caps: Dictionary = military_helicopter.call("get_asset_capabilities")
    var military_cargo_caps: Dictionary = military_cargo.call("get_asset_capabilities")
    print("AVIATION MODEL CAPABILITIES: fighter=%s patrol=%s helicopter=%s military_helicopter=%s military_cargo=%s" % [str(fighter_caps), str(patrol_caps), str(helicopter_caps), str(military_helicopter_caps), str(military_cargo_caps)])
    if not bool(fighter_caps.get("lod_available", false)):
        _fail("Modern fighter LOD2 model did not import or activate.")
        return
    if int(patrol_caps.get("propeller_nodes", 0)) < 4:
        _fail("Dedicated maritime patrol aircraft does not have four animated propellers.")
        return
    if int(helicopter_caps.get("rotor_nodes", 0)) < 1 or not bool(helicopter_caps.get("tail_rotor", false)):
        _fail("Playable helicopter is missing main or tail rotor animation.")
        return
    if int(military_cargo_caps.get("propeller_nodes", 0)) < 4:
        _fail("Military transport cargo aircraft does not have four animated propellers.")
        return
    if int(military_helicopter_caps.get("rotor_nodes", 0)) < 1 or not bool(military_helicopter_caps.get("tail_rotor", false)) or int(military_helicopter_caps.get("gear_nodes", 0)) < 2:
        _fail("Military transport helicopter is missing animated rotors or physical skids.")
        return
    if not (bool(fighter_caps.get("aileron_left", false)) or bool(fighter_caps.get("aileron_right", false)) or bool(fighter_caps.get("elevator", false)) or bool(fighter_caps.get("rudder", false))):
        _fail("Modern fighter model hierarchy did not expose any animated control surfaces.")
        return

    var trainer: Node3D = null
    for aircraft in get_nodes_in_group("playable_aircraft"):
        if str(aircraft.get("profile_id")) == "light_trainer":
            trainer = aircraft as Node3D
            break
    if player == null or trainer == null:
        _fail("Player or cockpit-accessible flight trainer is missing.")
        return
    if not trainer.has_method("enter_cockpit") or not trainer.has_method("exit_cockpit"):
        _fail("Aircraft cockpit entry/exit API is incomplete.")
        return
    if not trainer.call("enter_cockpit", player):
        _fail("Player could not enter the parked flight trainer.")
        return
    var cockpit_camera := trainer.get_node_or_null("CockpitCamera") as Camera3D
    if player.visible or cockpit_camera == null or not cockpit_camera.current:
        _fail("Cockpit entry did not transfer player visibility and camera.")
        return
    trainer.set("engine_running", true)
    trainer.set("throttle", 1.0)
    trainer.set("brake_applied", false)
    for _frame in range(90):
        await physics_frame
    var taxi_velocity: Vector3 = trainer.get("linear_velocity")
    if taxi_velocity.length() < 0.2:
        _fail("Trainer engine thrust did not produce physical taxi movement.")
        return
    trainer.set("throttle", 0.0)
    trainer.set("brake_applied", true)
    trainer.set("linear_velocity", Vector3.ZERO)
    trainer.set("angular_velocity", Vector3.ZERO)
    if not bool(trainer.call("exit_cockpit")):
        _fail("Player could not safely exit the stopped trainer.")
        return

    for profile_id in ["airliner", "modern_fighter", "maritime_patrol", "military_cargo", "light_helicopter", "military_transport_helicopter"]:
        var test_aircraft: Node3D = null
        for candidate in get_nodes_in_group("playable_aircraft"):
            if str(candidate.get("profile_id")) == profile_id:
                test_aircraft = candidate as Node3D
                break
        if test_aircraft == null:
            _fail("Playable aircraft class missing during physics acceptance: " + profile_id)
            return
        var parked_position := test_aircraft.global_position
        var parked_rotation := test_aircraft.global_rotation
        var starting_altitude := test_aircraft.global_position.y
        if not bool(test_aircraft.call("enter_cockpit", player)):
            _fail("Cockpit entry failed for aircraft class: " + profile_id)
            return
        test_aircraft.set("engine_running", true)
        test_aircraft.set("throttle", 1.0)
        test_aircraft.set("brake_applied", false)
        for _frame in range(60):
            await physics_frame
        if profile_id in ["light_helicopter", "military_transport_helicopter"]:
            if test_aircraft.global_position.y <= starting_altitude + 0.1:
                _fail("Helicopter collective did not generate physical vertical lift.")
                return
        else:
            var class_velocity: Vector3 = test_aircraft.get("linear_velocity")
            if class_velocity.length() <= 0.2:
                _fail("Aircraft engine thrust did not produce physical movement: " + profile_id)
                return
        test_aircraft.set("engine_running", false)
        test_aircraft.set("throttle", 0.0)
        test_aircraft.set("brake_applied", true)
        test_aircraft.set("linear_velocity", Vector3.ZERO)
        test_aircraft.set("angular_velocity", Vector3.ZERO)
        test_aircraft.global_position = parked_position
        test_aircraft.global_rotation = parked_rotation
        await physics_frame
        if not bool(test_aircraft.call("exit_cockpit")):
            _fail("Safe cockpit exit failed after class physics test: " + profile_id)
            return
    if not player.visible:
        _fail("Player did not become visible after exiting the trainer.")
        return

    print("AVIATION INTEGRATION TEST PASSED: airport runway, taxiway, apron and helipad collision; %d imported aircraft profiles; %d parked aircraft; cockpit entry/exit; physical trainer taxi thrust; airport map integration." % [ids.size(), int(status.get("aircraft_count", 0))])
    quit(0)

func _ray_hits_group(space: PhysicsDirectSpaceState3D, at: Vector3, group_name: String) -> bool:
    var query := PhysicsRayQueryParameters3D.create(at, at + Vector3(0.0, -8.0, 0.0))
    query.collision_mask = 1
    var hit := space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    return collider is Node and (collider as Node).is_in_group(group_name)

func _fail(message: String) -> void:
    push_error("AVIATION INTEGRATION TEST FAILED: " + message)
    quit(1)
