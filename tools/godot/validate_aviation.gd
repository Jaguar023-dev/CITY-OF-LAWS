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

    if player == null:
        _fail("Player is missing for flight acceptance.")
        return

    var fixed_wing_ids := ["light_trainer", "regional_turboprop", "airliner", "modern_fighter", "maritime_patrol", "military_cargo"]
    for profile_id in fixed_wing_ids:
        print("[AVIATION VALIDATION] Fixed-wing profile: " + profile_id)
        var aircraft := _find_playable_aircraft(profile_id)
        if aircraft == null:
            _fail("Playable fixed-wing class missing: " + profile_id)
            return
        var fixed_wing_ok: bool = await _run_fixed_wing_acceptance(aircraft, player, profile_id)
        if not fixed_wing_ok:
            return

    for profile_id in ["light_helicopter", "military_transport_helicopter"]:
        var aircraft := _find_playable_aircraft(profile_id)
        if aircraft == null:
            _fail("Playable helicopter class missing: " + profile_id)
            return
        var helicopter_ok: bool = await _run_helicopter_acceptance(aircraft, player, profile_id)
        if not helicopter_ok:
            return

    if not player.visible:
        _fail("Player did not become visible after the aircraft acceptance sequence.")
        return

    print("AVIATION FLIGHT ACCEPTANCE PASSED: six fixed-wing classes completed runway taxi, powered takeoff, airborne control response, staged physical descent, runway wheel contact, braking and cockpit exit; two helicopter classes completed collective takeoff, cyclic/yaw response, gravity-powered descent, skid contact and cockpit exit.")
    quit(0)

func _find_playable_aircraft(profile_id: String) -> Node3D:
    for candidate in get_nodes_in_group("playable_aircraft"):
        if str(candidate.get("profile_id")) == profile_id:
            return candidate as Node3D
    return null

func _run_fixed_wing_acceptance(aircraft: Node3D, player: Node3D, profile_id: String) -> bool:
    var body := aircraft as RigidBody3D
    if body == null:
        _fail("Aircraft is not a RigidBody3D: " + profile_id)
        return false
    var player_collision := player as CollisionObject3D
    if player_collision == null:
        _fail("Player has no collision object for cockpit isolation: " + profile_id)
        return false
    var original_player_layer := player_collision.collision_layer
    var original_player_mask := player_collision.collision_mask
    var profile := Catalog.get_profile(profile_id)
    var hull_radius := float(profile.get("hull_radius", 1.5))
    var stall_speed := float(profile.get("stall_speed", 25.0))
    var capabilities: Dictionary = body.call("get_asset_capabilities")
    if int(capabilities.get("gear_nodes", 0)) < 3:
        _fail("Physical landing wheels are missing on fixed-wing aircraft: " + profile_id)
        return false
    var parked_position := body.global_position
    var parked_rotation := body.global_rotation
    var runway_start := Vector3(450.0, hull_radius + 0.28, -440.0)
    body.global_position = runway_start
    body.global_rotation = Vector3(0.0, -PI * 0.5, 0.0)
    print("[AVIATION DIAGNOSTIC] %s initial pos=%s forward=%s mass=%.1f thrust=%.1f wing_area=%.1f stall=%.1f" % [
        profile_id, str(body.global_position), str(-body.global_basis.z), body.mass,
        float(profile.get("max_thrust", 0.0)), float(profile.get("wing_area", 0.0)), stall_speed
    ])
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.sleeping = false
    body.set("gear_down", true)
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", true)
    if not bool(body.call("enter_cockpit", player)):
        _fail("Cockpit entry failed before runway test: " + profile_id)
        return false
    if player_collision.collision_layer != 0 or player_collision.collision_mask != 0:
        _fail("Pilot collision was not disabled inside fixed-wing cockpit: " + profile_id)
        return false

    # Isolate runway/body collision stability before applying any thrust.
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", true)
    for ground_frame in range(30):
        await physics_frame
        if ground_frame < 8 or ground_frame % 10 == 9:
            var contact_names: Array[String] = []
            for collider in body.get_colliding_bodies():
                contact_names.append(str(collider.name))
            print("[AVIATION CONTACT TRACE] %s frame=%d pos=%s vel=%s angular=%s contacts=%d colliders=%s sleeping=%s" % [
                profile_id, ground_frame + 1, str(body.global_position), str(body.linear_velocity),
                str(body.angular_velocity), body.get_contact_count(), str(contact_names), str(body.sleeping)
            ])
    var unpowered_speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
    var unpowered_drift := Vector2(body.global_position.x - runway_start.x, body.global_position.z - runway_start.z).length()
    print("[AVIATION DIAGNOSTIC] %s unpowered-ground-test pos=%s velocity=%s horizontal_speed=%.3f drift=%.3f angular=%s contacts=%d ground=%s" % [
        profile_id, str(body.global_position), str(body.linear_velocity), unpowered_speed,
        unpowered_drift, str(body.angular_velocity), body.get_contact_count(), str(body.get("ground_contact"))
    ])
    if unpowered_speed > 2.0 or unpowered_drift > 1.5 or body.global_position.y < runway_start.y - 0.5:
        _fail("Unpowered aircraft ground stability failed for %s: speed=%.2f drift=%.2f" % [profile_id, unpowered_speed, unpowered_drift])
        return false
    body.global_position = runway_start
    body.global_rotation = Vector3(0.0, -PI * 0.5, 0.0)
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.sleeping = false

    # First prove controlled taxi acceleration on the runway surface.
    body.set("engine_running", true)
    body.set("throttle", 0.32)
    body.set("brake_applied", false)
    body.set_meta("aviation_validation_trace", true)
    print("[AVIATION TAXI STATE] %s before taxi engine=%s throttle=%.3f brake=%s freeze=%s physics=%s pilot=%s contacts=%d" % [
        profile_id, str(body.get("engine_running")), float(body.get("throttle")),
        str(body.get("brake_applied")), str(body.freeze), str(body.is_physics_processing()),
        str(body.get("pilot") != null), body.get_contact_count()
    ])
    var taxi_max_speed := 0.0
    var taxi_max_contacts := 0
    for taxi_frame in range(180):
        await physics_frame
        var frame_speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
        taxi_max_speed = maxf(taxi_max_speed, frame_speed)
        taxi_max_contacts = maxi(taxi_max_contacts, body.get_contact_count())
        if taxi_frame % 15 == 14:
            print("[AVIATION DIAGNOSTIC] %s taxi-frame=%d pos=%s velocity=%s speed=%.2f angular=%s contacts=%d ground=%s" % [
                profile_id, taxi_frame + 1, str(body.global_position), str(body.linear_velocity),
                frame_speed, str(body.angular_velocity), body.get_contact_count(), str(body.get("ground_contact"))
            ])
    var taxi_speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
    var taxi_distance := Vector2(body.global_position.x - runway_start.x, body.global_position.z - runway_start.z).length()
    var taxi_colliders: Array[String] = []
    for collider in body.get_colliding_bodies():
        taxi_colliders.append(str(collider.name))
    var runway_alignment := Vector3.RIGHT.dot(-body.global_basis.z.normalized())
    print("[AVIATION DIAGNOSTIC] %s after taxi pos=%s velocity=%s speed=%.2f angular=%s forward=%s alignment=%.3f contacts=%d colliders=%s" % [
        profile_id, str(body.global_position), str(body.linear_velocity), taxi_speed,
        str(body.angular_velocity), str(-body.global_basis.z), runway_alignment,
        body.get_contact_count(), str(taxi_colliders)
    ])
    print("[AVIATION TAXI STATE] %s after taxi engine=%s throttle=%.3f brake=%s freeze=%s physics=%s pilot=%s contacts=%d" % [
        profile_id, str(body.get("engine_running")), float(body.get("throttle")),
        str(body.get("brake_applied")), str(body.freeze), str(body.is_physics_processing()),
        str(body.get("pilot") != null), body.get_contact_count()
    ])
    body.set_meta("aviation_validation_trace", false)
    if taxi_speed < 1.0 or taxi_distance < 0.8 or taxi_speed > 20.0 or runway_alignment < 0.85 or body.global_position.x < 440.0 or body.global_position.x > 800.0 or absf(body.global_position.z + 440.0) > 18.0:
        _fail("Runway taxi was unstable for %s: speed=%.2f m/s distance=%.2f m alignment=%.3f angular=%s colliders=%s" % [
            profile_id, taxi_speed, taxi_distance, runway_alignment, str(body.angular_velocity), str(taxi_colliders)
        ])
        return false

    # Configure takeoff flaps before the roll, then rotate only after a
    # meaningful fraction of the aircraft's configured stall speed.
    body.set("flap_setting", 1.0 if bool(profile.get("flaps", false)) else 0.0)
    body.set("throttle", 1.0)
    Input.action_press("flight_pitch_up")
    var airborne := false
    var takeoff_speed := 0.0
    for frame_index in range(1200):
        await physics_frame
        takeoff_speed = Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
        if frame_index % 120 == 119:
            print("[AVIATION DIAGNOSTIC] %s takeoff frame=%d pos=%s velocity=%s forward=%s contacts=%d ground=%s throttle=%.2f" % [
                profile_id, frame_index + 1, str(body.global_position), str(body.linear_velocity),
                str(-body.global_basis.z), body.get_contact_count(), str(body.get("ground_contact")), float(body.get("throttle"))
            ])
        if body.global_position.y > runway_start.y + 2.0 and takeoff_speed > stall_speed * 0.80:
            airborne = true
            break
        if body.global_position.x > 790.0 or body.global_position.x < 430.0 or body.global_position.y < runway_start.y - 5.0:
            break
    Input.action_release("flight_pitch_up")
    if not airborne:
        _fail("Powered takeoff failed for %s: speed=%.2f m/s altitude=%.2f m" % [profile_id, takeoff_speed, body.global_position.y])
        return false

    # Prove roll and yaw inputs create angular response while airborne.
    Input.action_press("flight_roll_right")
    for _frame in range(36):
        await physics_frame
    Input.action_release("flight_roll_right")
    var roll_response: Vector3 = body.angular_velocity
    if roll_response.length() < 0.005:
        _fail("Airborne roll control produced no physical angular response: " + profile_id)
        return false
    var heading_before := -body.global_basis.z
    Input.action_press("flight_yaw_left")
    for _frame in range(45):
        await physics_frame
    Input.action_release("flight_yaw_left")
    var heading_after := -body.global_basis.z
    if heading_before.angle_to(heading_after) < 0.001:
        _fail("Airborne yaw control produced no heading response: " + profile_id)
        return false

    # Stage a short final approach above the same runway; the descent and touchdown are physics-driven.
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("gear_down", true)
    body.global_position = Vector3(620.0, hull_radius + 9.0, -440.0)
    body.global_rotation = Vector3(0.0, -PI * 0.5, 0.0)
    body.linear_velocity = Vector3(16.0, 0.0, 0.0)
    body.angular_velocity = Vector3.ZERO
    body.set("brake_applied", false)
    var landed := false
    for _frame in range(300):
        await physics_frame
        if body.get_contact_count() > 0 and body.global_position.y <= hull_radius + 1.0:
            landed = true
            break
    if not landed:
        _fail("Physical runway landing / wheel contact failed for %s: altitude=%.2f contacts=%d" % [profile_id, body.global_position.y, body.get_contact_count()])
        return false
    body.set("brake_applied", true)
    for _frame in range(150):
        await physics_frame
    var landing_speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
    if landing_speed > 2.5:
        _fail("Runway braking did not bring %s to a safe stop: %.2f m/s" % [profile_id, landing_speed])
        return false
    if not bool(body.call("exit_cockpit")):
        _fail("Safe post-landing cockpit exit failed: " + profile_id)
        return false
    if player_collision.collision_layer != original_player_layer or player_collision.collision_mask != original_player_mask:
        _fail("Player collision settings were not restored after fixed-wing flight: " + profile_id)
        return false

    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", true)
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.global_position = parked_position
    body.global_rotation = parked_rotation
    await physics_frame
    print("FIXED-WING ACCEPTED: %s taxi=%.1fm takeoff=%.1fm/s landing-stop=%.2fm/s" % [profile_id, taxi_distance, takeoff_speed, landing_speed])
    return true

func _run_helicopter_acceptance(aircraft: Node3D, player: Node3D, profile_id: String) -> bool:
    var body := aircraft as RigidBody3D
    if body == null:
        _fail("Helicopter is not a RigidBody3D: " + profile_id)
        return false
    var player_collision := player as CollisionObject3D
    if player_collision == null:
        _fail("Player has no collision object for helicopter cockpit isolation: " + profile_id)
        return false
    var original_player_layer := player_collision.collision_layer
    var original_player_mask := player_collision.collision_mask
    var profile := Catalog.get_profile(profile_id)
    var hull_radius := float(profile.get("hull_radius", 1.8))
    var capabilities: Dictionary = body.call("get_asset_capabilities")
    if int(capabilities.get("gear_nodes", 0)) < 2:
        _fail("Physical landing skids are missing on helicopter: " + profile_id)
        return false
    var parked_position := body.global_position
    var parked_rotation := body.global_rotation
    var pad_start := Vector3(748.0, hull_radius + 0.30, -290.0)
    body.global_position = pad_start
    body.global_rotation = Vector3.ZERO
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.sleeping = false
    body.set("gear_down", true)
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", true)
    if not bool(body.call("enter_cockpit", player)):
        _fail("Helicopter cockpit entry failed: " + profile_id)
        return false
    if player_collision.collision_layer != 0 or player_collision.collision_mask != 0:
        _fail("Pilot collision was not disabled inside helicopter cockpit: " + profile_id)
        return false
    body.set("engine_running", true)
    body.set("throttle", 0.82)
    body.set("brake_applied", false)
    for _frame in range(120):
        await physics_frame
    var climb_height := body.global_position.y - pad_start.y
    if climb_height < 2.0:
        _fail("Collective did not lift helicopter from pad %s: climb=%.2fm" % [profile_id, climb_height])
        return false

    # Test cyclic lateral translation and pedal yaw response independently of a path animation.
    var lateral_start := body.global_position.x
    Input.action_press("flight_roll_right")
    for _frame in range(60):
        await physics_frame
    Input.action_release("flight_roll_right")
    var lateral_travel := absf(body.global_position.x - lateral_start)
    if lateral_travel < 0.25:
        _fail("Helicopter cyclic did not produce lateral translation: " + profile_id)
        return false
    var heading_before := -body.global_basis.z
    Input.action_press("flight_yaw_left")
    for _frame in range(60):
        await physics_frame
    Input.action_release("flight_yaw_left")
    var heading_after := -body.global_basis.z
    if heading_before.angle_to(heading_after) < 0.0005:
        _fail("Helicopter yaw pedals did not change heading: " + profile_id)
        return false

    # Cut collective and allow gravity to settle the aircraft onto the helipad skids.
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", false)
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    var landed := false
    for _frame in range(360):
        await physics_frame
        if body.get_contact_count() > 0 and body.global_position.y <= hull_radius + 1.0:
            landed = true
            break
    if not landed:
        _fail("Helicopter gravity descent / skid contact failed for %s: altitude=%.2f contacts=%d" % [profile_id, body.global_position.y, body.get_contact_count()])
        return false
    body.set("brake_applied", true)
    for _frame in range(90):
        await physics_frame
    if body.linear_velocity.length() > 2.5:
        _fail("Helicopter did not settle safely on the helipad: " + profile_id)
        return false
    if not bool(body.call("exit_cockpit")):
        _fail("Safe helicopter cockpit exit failed: " + profile_id)
        return false
    if player_collision.collision_layer != original_player_layer or player_collision.collision_mask != original_player_mask:
        _fail("Player collision settings were not restored after helicopter flight: " + profile_id)
        return false
    body.set("engine_running", false)
    body.set("throttle", 0.0)
    body.set("brake_applied", true)
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.global_position = parked_position
    body.global_rotation = parked_rotation
    await physics_frame
    print("HELICOPTER ACCEPTED: %s collective-climb=%.2fm cyclic-travel=%.2fm skid-landing=PASS" % [profile_id, climb_height, lateral_travel])
    return true

func _ray_hits_group(space: PhysicsDirectSpaceState3D, at: Vector3, group_name: String) -> bool:
    var query := PhysicsRayQueryParameters3D.create(at, at + Vector3(0.0, -8.0, 0.0))
    query.collision_mask = 1
    var hit := space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    return collider is Node and (collider as Node).is_in_group(group_name)

func _fail(message: String) -> void:
    push_error("AVIATION INTEGRATION TEST FAILED: " + message)
    quit(1)
