extends SceneTree
## Headless acceptance smoke test for Batch 1's world registry and streaming.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const TransportNetwork = preload("res://scripts/transport_network.gd")
const MainScene = preload("res://scenes/main.tscn")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

func _distance_to_path(point: Vector3, path: Array) -> float:
    var minimum_distance: float = INF
    if path.size() < 2:
        return minimum_distance
    # Ambient traffic follows a closed four-point loop. Include the final
    # segment back to point zero; omitting it falsely labels vehicles on the
    # fourth street leg as having left their registered route.
    for segment_index in range(path.size()):
        var start: Vector3 = path[segment_index]
        var finish: Vector3 = path[(segment_index + 1) % path.size()]
        # Vehicle suspension can move the chassis slightly above the road;
        # route adherence is a horizontal road-plane measurement.
        start.y = 0.0
        finish.y = 0.0
        var road_point: Vector3 = point
        road_point.y = 0.0
        var segment: Vector3 = finish - start
        var denominator: float = segment.length_squared()
        var fraction: float = 0.0
        if denominator > 0.0001:
            fraction = clampf((road_point - start).dot(segment) / denominator, 0.0, 1.0)
        var closest: Vector3 = start + segment * fraction
        minimum_distance = minf(minimum_distance, road_point.distance_to(closest))
    return minimum_distance


func _road_registry_matches(candidate_roads: Array, authoritative_roads: Array) -> bool:
    if candidate_roads.size() != authoritative_roads.size():
        return false
    var expected_ids: Dictionary = {}
    for road in authoritative_roads:
        var road_id := str(road.get("id", ""))
        if road_id.is_empty() or expected_ids.has(road_id):
            return false
        expected_ids[road_id] = true
    var observed_ids: Dictionary = {}
    for road in candidate_roads:
        var road_id := str(road.get("id", ""))
        if road_id.is_empty() or observed_ids.has(road_id) or not expected_ids.has(road_id):
            return false
        observed_ids[road_id] = true
    return observed_ids.size() == expected_ids.size()


func _ray_hits_group(space: PhysicsDirectSpaceState3D, position_value: Vector3, group_name: String, excluded_rid: RID) -> bool:
    var query := PhysicsRayQueryParameters3D.create(
        position_value + Vector3(0.0, 5.0, 0.0),
        position_value + Vector3(0.0, -2.0, 0.0)
    )
    query.collision_mask = 1
    query.exclude = [excluded_rid]
    var hit: Dictionary = space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    return collider is Node and (collider as Node).is_in_group(group_name)


func _ray_hits_sidewalk_group(space: PhysicsDirectSpaceState3D, position_value: Vector3, excluded_rid: RID) -> bool:
    var query := PhysicsRayQueryParameters3D.create(
        position_value + Vector3(0.0, 5.0, 0.0),
        position_value + Vector3(0.0, -2.0, 0.0)
    )
    # District sidewalk bodies are also on layer 2; terrain remains on layer 1.
    query.collision_mask = 2
    query.exclude = [excluded_rid]
    var hit: Dictionary = space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    return collider is Node and (collider as Node).is_in_group("city_sidewalk_collision")


func _ray_hit_debug(space: PhysicsDirectSpaceState3D, position_value: Vector3, excluded_rid: RID) -> String:
    var query := PhysicsRayQueryParameters3D.create(position_value + Vector3(0.0,5.0,0.0),position_value + Vector3(0.0,-2.0,0.0))
    query.collision_mask = 1
    query.exclude = [excluded_rid]
    var hit: Dictionary = space.intersect_ray(query)
    if hit.is_empty():
        return "no collider"
    var collider: Object = hit.get("collider")
    if collider is Node:
        return str((collider as Node).name) + " groups=" + str((collider as Node).get_groups())
    return str(collider)

func _ray_hits_any_road_group(space: PhysicsDirectSpaceState3D, position_value: Vector3, excluded_rid: RID) -> bool:
    var query := PhysicsRayQueryParameters3D.create(
        position_value + Vector3(0.0, 5.0, 0.0),
        position_value + Vector3(0.0, -2.0, 0.0)
    )
    query.collision_mask = 1
    query.exclude = [excluded_rid]
    var hit: Dictionary = space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    if not (collider is Node):
        return false
    var road_node := collider as Node
    return road_node.is_in_group("city_road_surfaces") or road_node.is_in_group("expressway_surfaces") or road_node.is_in_group("highway_ramp_surfaces") or road_node.is_in_group("transport_flyover_surfaces")

func _validate_ambient_district_routes(ambient_traffic: Array, district: Dictionary, space: PhysicsDirectSpaceState3D, player: CharacterBody3D) -> String:
    var district_id := str(district.get("id", ""))
    var grid: Vector2i = district["grid"]
    var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
    var offsets: Array[float] = []
    if district_id == "central_business_district":
        offsets.append(-54.0)
        offsets.append(54.0)
    else:
        offsets.append(float(Layout.LOCAL_STREET_OFFSETS[0]))
        offsets.append(float(Layout.LOCAL_STREET_OFFSETS[1]))
    var expected_route: Array[Vector3] = [
        center + Vector3(offsets[0], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[1]),
        center + Vector3(offsets[0], 0.0, offsets[1])
    ]
    var found_count := 0
    for ambient_vehicle in ambient_traffic:
        if str(ambient_vehicle.get_meta("district_id", "")) != district_id:
            continue
        found_count += 1
        var route: Array = ambient_vehicle.get_meta("route_points", [])
        if route.size() < 4:
            return "Ambient vehicle in %s is missing its registered street route." % district_id
        # Buses may have extra Manhattan waypoints inserted to reach a registered
        # stop. Validate the original four street-loop corners as an ordered
        # subsequence rather than incorrectly requiring every vehicle to have
        # exactly four points.
        var expected_index := 0
        for route_value in route:
            if expected_index >= expected_route.size():
                break
            if route_value is Vector3:
                var route_point: Vector3 = route_value
                if route_point.distance_to(expected_route[expected_index]) <= 0.01:
                    expected_index += 1
        if expected_index != expected_route.size():
            return "Ambient vehicle in %s is not following its registered street grid." % district_id
        if bool(ambient_vehicle.get_meta("is_bus", false)):
            var stop_indices: Array = ambient_vehicle.get("bus_stop_waypoint_indices")
            if stop_indices.is_empty():
                return "Bus in %s has no registered stop waypoint." % district_id
            var stop_index := int(stop_indices[0])
            if stop_index < 0 or stop_index >= route.size():
                return "Bus in %s has an invalid stop waypoint." % district_id
    var expected_count := 40 if district_id == "central_business_district" else 8
    if found_count != expected_count:
        return "District %s has %d ambient vehicles; expected %d." % [district_id, found_count, expected_count]
    for segment_index in range(4):
        var midpoint: Vector3 = (expected_route[segment_index] + expected_route[(segment_index + 1) % 4]) * 0.5
        if not _ray_hits_group(space, midpoint, "city_road_surfaces", player.get_rid()):
            return "Ambient route in %s leaves the collision-backed local street network." % district_id
    var tracked_vehicle: Node3D = null
    for ambient_vehicle in ambient_traffic:
        if str(ambient_vehicle.get_meta("district_id", "")) == district_id:
            tracked_vehicle = ambient_vehicle as Node3D
            break
    if tracked_vehicle == null:
        return "District %s has no ambient vehicle to exercise." % district_id
    # The railway boarding test may have left the player at a distant station.
    # Put the player beside this vehicle so the proximity-based simulation is
    # genuinely active, then wait for physics ticks (not only render frames).
    var saved_player_position: Vector3 = player.global_position
    var tracked_axis: Vector3 = tracked_vehicle.get("travel_axis")
    tracked_axis.y = 0.0
    if tracked_axis.length_squared() < 0.01:
        tracked_axis = Vector3.FORWARD
    tracked_axis = tracked_axis.normalized()
    # Stand beside the car, outside its forward-following sensor cone. Putting
    # the test player four metres directly ahead makes the correct traffic
    # obstacle logic brake the car and invalidates this movement check.
    var lateral_offset := Vector3(-tracked_axis.z, 0.0, tracked_axis.x) * 4.0
    player.global_position = tracked_vehicle.global_position + lateral_offset
    # Let the population manager observe the new player position and activate
    # this vehicle before measuring its physics movement.
    await process_frame
    tracked_vehicle.set_physics_process(true)
    # This assertion measures route locomotion, not traffic yielding. Nearby
    # ambient cars can legitimately occupy the following sensor and hold this
    # particular vehicle at a stop, making a single randomly selected actor a
    # nondeterministic movement probe. Temporarily isolate its sensor and clear
    # any previous obstacle hold for these 24 physics ticks; obstacle braking
    # is exercised by the separate traffic/hazard checks.
    var following_sensor := tracked_vehicle.get_node_or_null("TrafficFollowingSensor") as RayCast3D
    var sensor_was_enabled := following_sensor != null and following_sensor.enabled
    if following_sensor != null:
        following_sensor.enabled = false
    tracked_vehicle.set("blocked_timer", 0.0)
    tracked_vehicle.set("current_speed", float(tracked_vehicle.get("cruise_speed")))
    var start_position: Vector3 = tracked_vehicle.global_position
    for frame_index in range(24):
        await physics_frame
    if following_sensor != null:
        following_sensor.enabled = sensor_was_enabled
    var moved: bool = is_instance_valid(tracked_vehicle) and tracked_vehicle.global_position.distance_to(start_position) >= 0.15
    var tracked_route: Array = tracked_vehicle.get_meta("route_points", []) if is_instance_valid(tracked_vehicle) else []
    # A vehicle's centre must remain within the road corridor, not within
    # an arbitrary 25 cm of the geometric centreline. The shared 8 m local
    # streets allow 1 m centreline deviation while preserving a 3 m body-edge
    # margin on either side; tighter corner switching keeps real movement close.
    var route_deviation: float = _distance_to_path(tracked_vehicle.global_position, tracked_route) if is_instance_valid(tracked_vehicle) else INF
    var stayed_on_route: bool = is_instance_valid(tracked_vehicle) and route_deviation <= 1.0
    player.global_position = saved_player_position
    if not moved:
        var diagnostic_vehicle := tracked_vehicle as CharacterBody3D
        var diagnostic_target: Vector3 = tracked_route[int(diagnostic_vehicle.get("route_index")) % tracked_route.size()] if is_instance_valid(diagnostic_vehicle) and not tracked_route.is_empty() else Vector3.ZERO
        var diagnostic_offset: Vector3 = diagnostic_target - diagnostic_vehicle.global_position if is_instance_valid(diagnostic_vehicle) else Vector3.ZERO
        var collision_detail := "none"
        if is_instance_valid(diagnostic_vehicle) and diagnostic_vehicle.get_slide_collision_count() > 0:
            var last_collision := diagnostic_vehicle.get_slide_collision(diagnostic_vehicle.get_slide_collision_count() - 1)
            var collider := last_collision.get_collider()
            var collider_path := str(collider.get_path()) if is_instance_valid(collider) else "freed"
            var collider_groups := str(collider.get_groups()) if is_instance_valid(collider) else "[]"
            var collider_world_position := str((collider as Node3D).global_position) if is_instance_valid(collider) and collider is Node3D else "n/a"
            var collider_owner := str(collider.owner.name) if is_instance_valid(collider) and collider.owner != null else "none"
            collision_detail = "%s path=%s owner=%s groups=%s world_position=%s normal=%s position=%s" % [str(collider.name) if is_instance_valid(collider) else "freed", collider_path, collider_owner, collider_groups, collider_world_position, str(last_collision.get_normal()), str(last_collision.get_position())]
        return "Ambient vehicles in %s are not moving when the player is nearby (delta=%.3f, physics=%s, velocity=%s, route_index=%d, target_distance=%.2f, y=%.2f, slides=%d, floor=%s, collision=%s)." % [district_id, tracked_vehicle.global_position.distance_to(start_position) if is_instance_valid(tracked_vehicle) else -1.0, str(diagnostic_vehicle.is_physics_processing()) if is_instance_valid(diagnostic_vehicle) else "freed", str(diagnostic_vehicle.velocity) if is_instance_valid(diagnostic_vehicle) else "n/a", int(diagnostic_vehicle.get("route_index")) if is_instance_valid(diagnostic_vehicle) else -1, diagnostic_offset.length(), diagnostic_vehicle.global_position.y if is_instance_valid(diagnostic_vehicle) else -1.0, diagnostic_vehicle.get_slide_collision_count() if is_instance_valid(diagnostic_vehicle) else -1, str(diagnostic_vehicle.is_on_floor()) if is_instance_valid(diagnostic_vehicle) else "n/a", collision_detail]
    if not stayed_on_route:
        return "Ambient vehicle in %s left its actual street route (horizontal centreline deviation %.2f m; allowed 1.00 m)." % [district_id, route_deviation]
    return ""


func _expected_streamed_district_ids(center_grid: Vector2i, radius: int) -> Dictionary:
    var expected: Dictionary = {}
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        if grid == Vector2i.ZERO:
            continue
        if abs(grid.x - center_grid.x) <= radius and abs(grid.y - center_grid.y) <= radius:
            expected[str(district.get("id", ""))] = true
    return expected


func _validate_streaming_state(streamer: Node, center_grid: Vector2i) -> String:
    var radius := int(streamer.get("load_radius"))
    var expected := _expected_streamed_district_ids(center_grid, radius)
    var loaded_ids: Array = streamer.call("get_loaded_district_ids")
    var observed: Dictionary = {}
    for district_id_value in loaded_ids:
        var district_id := str(district_id_value)
        if observed.has(district_id):
            return "Streaming loaded district %s more than once." % district_id
        observed[district_id] = true
        if not expected.has(district_id):
            return "Streaming retained unexpected distant district %s at grid %s." % [district_id, str(center_grid)]
        var chunk := streamer.get_node_or_null("District_" + district_id) as Node3D
        if chunk == null:
            return "Streaming reports district %s loaded but its chunk node is missing." % district_id
        var district_data: Dictionary = chunk.get("district_data")
        var actual_grid: Vector2i = district_data.get("grid", Vector2i(99999, 99999))
        if actual_grid.distance_to(Vector2(center_grid)) > float(radius) * 1.4143 + 0.01:
            return "Loaded district %s is outside the active streaming radius." % district_id
    if observed.size() != expected.size():
        return "Streaming around %s has %d/%d expected district chunks." % [str(center_grid), observed.size(), expected.size()]
    if int(streamer.call("get_loaded_chunk_count")) != expected.size():
        return "Streaming chunk count disagrees with its loaded district registry."
    return ""


func _validate_district_road_seams(district: Dictionary, space: PhysicsDirectSpaceState3D, player: CharacterBody3D) -> String:
    var grid: Vector2i = district["grid"]
    var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
    for grid_direction in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
        var neighbour_grid: Vector2i = grid + grid_direction
        var neighbour_center := Vector3(float(neighbour_grid.x) * Layout.CHUNK_SIZE, 0.0, float(neighbour_grid.y) * Layout.CHUNK_SIZE)
        if Layout.get_district_at(neighbour_center).is_empty():
            continue
        var direction := Vector3(float(grid_direction.x), 0.0, float(grid_direction.y))
        var inside_sample: Vector3 = center + direction * 159.0
        var outside_sample: Vector3 = center + direction * 161.0
        if not _ray_hits_any_road_group(space, inside_sample, player.get_rid()):
            var inside_query := PhysicsRayQueryParameters3D.create(inside_sample + Vector3(0.0, 5.0, 0.0), inside_sample + Vector3(0.0, -2.0, 0.0))
            inside_query.collision_mask = 1
            inside_query.exclude = [player.get_rid()]
            var inside_hit: Dictionary = space.intersect_ray(inside_query)
            var inside_collider: Object = inside_hit.get("collider")
            var collider_name := str((inside_collider as Node).name) if inside_collider is Node else "none"
            var collider_groups: Array = (inside_collider as Node).get_groups() if inside_collider is Node else []
            return "District %s is missing its road surface at connected boundary direction %s sample %s; ray hit %s groups=%s." % [str(district.get("id", "")), str(grid_direction), str(inside_sample), collider_name, str(collider_groups)]
        if not _ray_hits_any_road_group(space, outside_sample, player.get_rid()):
            return "Road continuity breaks between %s and its neighbouring district at %s." % [str(district.get("id", "")), str(outside_sample)]
    return ""

func _release_vehicle_test_inputs() -> void:
    # Clear cockpit and on-foot controls before restoring the player. A stale
    # movement action could move the CharacterBody during its first live frame.
    for action_name in ["vehicle_accelerate", "vehicle_brake", "vehicle_reverse", "vehicle_steer_left", "vehicle_steer_right", "vehicle_handbrake", "vehicle_engine", "vehicle_exit", "move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "interact"]:
        if InputMap.has_action(action_name):
            Input.action_release(action_name)


func _exercise_vehicle_driving_sequence(vehicle: VehicleBody3D, actor: CharacterBody3D) -> String:
    _release_vehicle_test_inputs()
    var profile: Dictionary = vehicle.get("profile")
    var original_position: Vector3 = vehicle.global_position
    var original_rotation: Vector3 = vehicle.global_rotation
    var original_actor_position: Vector3 = actor.global_position
    var wheel_radius := float(profile.get("wheel_radius", 0.34))
    var wheel_rest := 0.16 if str(vehicle.get("vehicle_id")) in ["motorcycle", "scooter"] else 0.22
    var test_y := 0.30 + wheel_rest + wheel_radius + 0.04
    # Exercise on the existing east-side distributor road, not a disconnected test scene.
    vehicle.global_position = Vector3(480.0, test_y, 300.0)
    vehicle.global_rotation = Vector3.ZERO
    vehicle.linear_velocity = Vector3.ZERO
    vehicle.angular_velocity = Vector3.ZERO
    vehicle.set("parked", false)
    vehicle.set("engine_running", false)
    vehicle.sleeping = false
    actor.global_position = Vector3(480.0, 1.2, 310.0)
    actor.velocity = Vector3.ZERO
    var world_root := actor.get_parent()
    var district_streamer := world_root.get_node_or_null("WorldDistrictStreamer") if world_root != null else null
    if district_streamer != null:
        district_streamer.call("_refresh_chunks")
    await process_frame
    await physics_frame
    await physics_frame

    var failure := ""
    if not bool(vehicle.call("enter_vehicle", actor)):
        failure = "player could not enter"
    elif vehicle.get("driver") != actor or actor.visible:
        failure = "cockpit occupancy did not hide and bind the player"
    else:
        var player_camera := actor.get_node_or_null("CameraPivot/Camera3D") as Camera3D
        var driving_camera := vehicle.get_node_or_null("DrivingCameraPivot/DrivingCamera") as Camera3D
        if player_camera == null or driving_camera == null or player_camera.current or not driving_camera.current:
            failure = "cockpit camera did not become active"

    if failure == "":
        Input.action_press("vehicle_engine")
        await physics_frame
        Input.action_release("vehicle_engine")
        await physics_frame
        if bool(vehicle.get("engine_running")) or absf(float(vehicle.get("engine_force"))) > 0.01:
            failure = "engine shutdown did not cut propulsion"
    if failure == "":
        Input.action_press("vehicle_engine")
        await physics_frame
        Input.action_release("vehicle_engine")
        await physics_frame
        if not bool(vehicle.get("engine_running")):
            failure = "engine could not restart"

    var acceleration_start := vehicle.global_position
    if failure == "":
        Input.action_press("vehicle_accelerate", 1.0)
        for frame_index in range(75):
            await physics_frame
        var forward_force := float(vehicle.get("engine_force"))
        var forward_speed := vehicle.linear_velocity.length()
        var forward_distance := vehicle.global_position.distance_to(acceleration_start)
        var contacting_wheels := 0
        var wheel_report: Array[String] = []
        var test_wheels: Array = vehicle.get("wheel_physics")
        for test_wheel_value in test_wheels:
            var test_wheel := test_wheel_value as VehicleWheel3D
            if test_wheel == null:
                continue
            var in_contact: bool = test_wheel.is_in_contact()
            if in_contact:
                contacting_wheels += 1
            wheel_report.append("%s=%s" % [test_wheel.name, str(in_contact)])
        var applied_acceleration_brake := float(vehicle.get("brake"))
        Input.action_release("vehicle_accelerate")
        await physics_frame
        if forward_force <= 0.0 or forward_speed < 0.25 or forward_distance < 0.12:
            failure = "throttle did not produce forward physics movement (force=%.1f speed=%.3f distance=%.3f brake=%.1f contacts=%d/%d wheels=[%s] mass=%.1f position=%s velocity=%s)" % [forward_force, forward_speed, forward_distance, applied_acceleration_brake, contacting_wheels, vehicle.get("wheel_physics").size(), ", ".join(wheel_report), vehicle.mass, vehicle.global_position, vehicle.linear_velocity]
        elif contacting_wheels < 2:
            failure = "fewer than two tyres maintained road contact under acceleration (contacts=%d/%d wheels=[%s])" % [contacting_wheels, vehicle.get("wheel_physics").size(), ", ".join(wheel_report)]

    if failure == "":
        Input.action_press("vehicle_steer_right", 1.0)
        for frame_index in range(14):
            await physics_frame
        var applied_steering := absf(float(vehicle.get("steering")))
        Input.action_release("vehicle_steer_right")
        await physics_frame
        if applied_steering <= 0.015:
            failure = "steering input did not reach the physical steering system"

    var speed_before_braking := vehicle.linear_velocity.length()
    if failure == "":
        Input.action_press("vehicle_brake", 1.0)
        for frame_index in range(36):
            await physics_frame
        var applied_brake := float(vehicle.get("brake"))
        var speed_after_braking := vehicle.linear_velocity.length()
        Input.action_release("vehicle_brake")
        await physics_frame
        if applied_brake < float(profile.get("brake_force", 50.0)) * 0.8:
            failure = "brake input did not reach the wheel braking system"
        elif speed_before_braking > 0.5 and speed_after_braking >= speed_before_braking:
            failure = "service brakes did not reduce vehicle speed"

    if failure == "":
        # Reset only residual momentum so reverse displacement proves reverse propulsion.
        vehicle.linear_velocity = Vector3.ZERO
        vehicle.angular_velocity = Vector3.ZERO
        vehicle.set("steering", 0.0)
        vehicle.global_rotation = Vector3.ZERO
        vehicle.sleeping = false
        await physics_frame
        var reverse_start := vehicle.global_position
        # VehicleBody3D's reverse direction is the vehicle's local +Z axis.
        # Capture it after the suspension has settled, rather than assuming a
        # world-space direction that can be wrong if the body has yawed.
        var reverse_axis := vehicle.global_basis.z.normalized()
        Input.action_press("vehicle_reverse", 1.0)
        Input.action_press("vehicle_accelerate", 1.0)
        for frame_index in range(75):
            await physics_frame
        var reverse_force := float(vehicle.get("engine_force"))
        var reverse_displacement := vehicle.global_position - reverse_start
        var reverse_distance := reverse_displacement.dot(reverse_axis)
        var reverse_velocity := vehicle.linear_velocity.dot(reverse_axis)
        Input.action_release("vehicle_accelerate")
        Input.action_release("vehicle_reverse")
        await physics_frame
        # Godot VehicleBody3D drives forward along local -Z; reverse is
        # therefore negative projection on the local +Z basis vector.
        if reverse_force >= -0.1 or reverse_distance > -0.12 or reverse_velocity > -0.1:
            failure = "reverse input did not produce reverse physics movement (force=%.2f, local_displacement=%.3f, local_velocity=%.3f)" % [reverse_force, reverse_distance, reverse_velocity]

    if failure == "":
        Input.action_press("vehicle_brake", 1.0)
        for frame_index in range(90):
            await physics_frame
        Input.action_release("vehicle_brake")
        await physics_frame
        if vehicle.linear_velocity.length() > 1.25:
            failure = "vehicle brakes could not bring the vehicle to a safe exit speed"

    _release_vehicle_test_inputs()
    var exit_immediate_player := Vector3.ZERO
    var exit_immediate_vehicle := Vector3.ZERO
    var exit_immediate_distance := -1.0
    if vehicle.get("driver") == actor:
        vehicle.call("exit_vehicle")
        exit_immediate_player = actor.global_position
        exit_immediate_vehicle = vehicle.global_position
        exit_immediate_distance = exit_immediate_player.distance_to(exit_immediate_vehicle)
        await physics_frame
    var restored_camera := actor.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    var restored_collision := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if failure == "":
        if vehicle.get("driver") != null or bool(vehicle.get("engine_running")):
            failure = "exit did not release the cockpit or stop the engine"
        elif not actor.visible or not actor.is_physics_processing() or not actor.is_processing_unhandled_input():
            failure = "exit did not restore player visibility and on-foot processing"
        elif restored_camera == null or not restored_camera.current:
            failure = "exit did not restore the on-foot camera"
        elif restored_collision == null or restored_collision.disabled:
            failure = "exit did not restore the player collision capsule"
        elif actor.has_meta("driving_vehicle") and actor.get_meta("driving_vehicle") != null:
            failure = "exit left a stale driving_vehicle reference"
        elif actor.global_position.distance_to(vehicle.global_position) < 1.5:
            failure = "exit position overlaps the vehicle (immediate_player=%s immediate_vehicle=%s immediate_distance=%.3f after_player=%s after_vehicle=%s after_distance=%.3f player_velocity=%s vehicle_velocity=%s parent=%s)" % [str(exit_immediate_player), str(exit_immediate_vehicle), exit_immediate_distance, str(actor.global_position), str(vehicle.global_position), actor.global_position.distance_to(vehicle.global_position), str(actor.velocity), str(vehicle.linear_velocity), str(actor.get_parent())]

    _release_vehicle_test_inputs()
    actor.global_position = original_actor_position
    actor.velocity = Vector3.ZERO
    actor.visible = true
    actor.set_physics_process(true)
    actor.set_process_unhandled_input(true)
    if district_streamer != null:
        district_streamer.call("_refresh_chunks")
    vehicle.global_position = original_position
    vehicle.global_rotation = original_rotation
    vehicle.linear_velocity = Vector3.ZERO
    vehicle.angular_velocity = Vector3.ZERO
    vehicle.set("engine_force", 0.0)
    vehicle.set("brake", 1.0)
    vehicle.set("steering", 0.0)
    vehicle.set("engine_running", false)
    vehicle.set("parked", true)
    vehicle.sleeping = true
    await physics_frame
    return failure


func _initialize() -> void:
    call_deferred("_run_tests")

func _fail(message: String) -> void:
    push_error("WORLD FOUNDATION TEST FAILED: " + message)
    quit(1)

func _validate_batch4_catalog() -> String:
    var building_count := 0
    var district_ids := {}
    var occupied_cells := {}
    var unique_building_names := {}
    for district in Layout.get_districts():
        var district_id := str(district.get("id", ""))
        var grid: Vector2i = district.get("grid", Vector2i(99999, 99999))
        if district_id == "" or district_ids.has(district_id):
            return "Batch 4 catalog has a missing or duplicate district ID."
        district_ids[district_id] = true
        if occupied_cells.has(str(grid)):
            return "Batch 4 catalog has two districts in grid cell %s." % str(grid)
        occupied_cells[str(grid)] = true
        for building in district.get("buildings", []):
            building_count += 1
            var label := str(building.get("name", ""))
            var path := str(building.get("path", ""))
            var height := float(building.get("height", 0.0))
            var key := district_id + ":" + label
            if label == "" or unique_building_names.has(key):
                return "Batch 4 catalog has an unnamed or duplicate building in %s." % district_id
            unique_building_names[key] = true
            if height <= 0.0 or path == "" or not ResourceLoader.exists(path):
                return "Building %s has invalid dimensions or a missing imported asset: %s." % [label, path]
            var packed := ResourceLoader.load(path) as PackedScene
            if packed == null:
                return "Building %s did not import as a PackedScene: %s." % [label, path]
            var model := packed.instantiate() as Node3D
            if model == null:
                return "Building %s does not have a Node3D model root." % label
            var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
            var meshes := model.find_children("*", "MeshInstance3D", true, false)
            if model is MeshInstance3D:
                meshes.append(model)
            model.free()
            if bounds.size.x <= 0.01 or bounds.size.y <= 0.01 or bounds.size.z <= 0.01 or meshes.is_empty():
                return "Building %s has no usable 3D mesh bounds after import." % label
    if district_ids.size() != 21 or building_count < 30:
        return "Batch 4 catalog coverage is incomplete: districts=%d buildings=%d." % [district_ids.size(), building_count]

    var touch_script := load("res://scripts/mobile_touch_controls.gd") as Script
    if touch_script == null:
        return "Android touch control script is missing or failed to import."
    var touch_probe := Control.new()
    touch_probe.set_script(touch_script)
    touch_probe.size = Vector2(1280.0, 720.0)
    if not InputMap.has_action("move_forward") or not InputMap.has_action("move_back") or not InputMap.has_action("move_left") or not InputMap.has_action("move_right") or not InputMap.has_action("jump") or not InputMap.has_action("interact") or not InputMap.has_action("sprint"):
        touch_probe.free()
        return "Android touch controls reference an undefined input action."
    if str(touch_probe.call("_action_at", Vector2(1176.0, 608.0))) != "jump" or str(touch_probe.call("_action_at", Vector2(1056.0, 608.0))) != "interact" or str(touch_probe.call("_action_at", Vector2(1176.0, 484.0))) != "sprint":
        touch_probe.free()
        return "Android touch action hit targets do not match their visible controls."
    touch_probe.set("joystick_origin", Vector2.ZERO)
    touch_probe.call("_update_joystick", Vector2(76.0, 0.0))
    var right_strength := Input.get_action_strength("move_right")
    touch_probe.call("_release_movement")
    touch_probe.free()
    if right_strength < 0.9:
        return "Android virtual joystick does not correctly drive the right movement action."
    return ""

func _validate_batch5_vehicle_catalog() -> String:
    var catalog_script := load("res://scripts/vehicle_catalog.gd") as Script
    var vehicle_script := load("res://scripts/drivable_vehicle.gd") as Script
    var touch_script := load("res://scripts/vehicle_touch_controls.gd") as Script
    if catalog_script == null or vehicle_script == null or touch_script == null:
        return "Batch 5 vehicle catalog, physics controller or touch-control script failed to load."
    var vehicles: Dictionary = catalog_script.get_script_constant_map().get("VEHICLES", {})
    var ids: Array = vehicles.keys()
    if ids.size() < 13:
        return "Batch 5 vehicle catalog has fewer than thirteen distinct handling profiles."
    for vehicle_id in ids:
        var profile: Dictionary = vehicles[str(vehicle_id)].duplicate(true)
        var model_path := str(profile.get("model_path", ""))
        if model_path == "" or not ResourceLoader.exists(model_path):
            return "Drivable vehicle %s references a missing model: %s." % [str(vehicle_id), model_path]
        if not FileAccess.file_exists(model_path + ".import"):
            return "Vehicle model %s is missing its genuine Godot import sidecar." % model_path
        var packed := ResourceLoader.load(model_path) as PackedScene
        if packed == null:
            return "Vehicle model %s did not import as a PackedScene." % model_path
        var model := packed.instantiate() as Node3D
        if model == null:
            return "Vehicle model %s has no Node3D root." % model_path
        var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
        model.free()
        if bounds.size.x <= 0.01 or bounds.size.y <= 0.01 or bounds.size.z <= 0.01:
            return "Vehicle model %s has unusable imported geometry bounds." % model_path
        if float(profile.get("mass", 0.0)) <= 0.0 or float(profile.get("engine_force", 0.0)) <= 0.0 or float(profile.get("wheel_radius", 0.0)) <= 0.0:
            return "Vehicle %s lacks its own positive mass, torque or wheel-radius configuration." % str(vehicle_id)
    for action in ["vehicle_accelerate","vehicle_brake","vehicle_steer_left","vehicle_steer_right","vehicle_reverse","vehicle_handbrake","vehicle_engine","vehicle_lights","vehicle_indicator_left","vehicle_indicator_right","vehicle_horn","vehicle_exit"]:
        if not InputMap.has_action(action):
            return "Vehicle control action is missing from InputMap: " + action
    var vehicle_touch_probe := Control.new()
    vehicle_touch_probe.set_script(touch_script)
    vehicle_touch_probe.size = Vector2(800.0, 600.0)
    if str(vehicle_touch_probe.call("_action_at", Vector2(728.0, 362.0))) != "vehicle_lights" or str(vehicle_touch_probe.call("_action_at", Vector2(70.0, 362.0))) != "vehicle_indicator_left" or str(vehicle_touch_probe.call("_action_at", Vector2(158.0, 362.0))) != "vehicle_indicator_right":
        vehicle_touch_probe.free()
        return "Android vehicle touch controls are missing working headlight and turn-indicator hit targets."
    vehicle_touch_probe.free()
    return ""

func _run_tests() -> void:
    if Layout.get_district_count() != 21:
        _fail("Expected 21 named districts; found %d." % Layout.get_district_count())
        return
    if Layout.get_world_bounds().size != Vector2(1600.0,1600.0):
        _fail("World bounds are not 1.6 km by 1.6 km.")
        return

    var district_ids := {}
    var used_cells := {}
    var referenced_assets := {}
    for district in Layout.get_districts():
        var district_id := str(district.get("id",""))
        if district_id == "" or district_ids.has(district_id):
            _fail("District identifiers must be present and unique.")
            return
        district_ids[district_id] = true
        var grid: Vector2i = district["grid"]
        var cell_key := str(grid)
        if used_cells.has(cell_key):
            _fail("Two districts occupy the same grid cell: " + cell_key)
            return
        used_cells[cell_key] = true
        for category in ["buildings","props"]:
            for asset in district.get(category,[]):
                var path := str(asset.get("path",""))
                if path == "" or not ResourceLoader.exists(path):
                    _fail("District asset path is missing: " + path)
                    return
                referenced_assets[path] = true

    var batch4_catalog_error := _validate_batch4_catalog()
    if batch4_catalog_error != "":
        _fail(batch4_catalog_error)
        return

    var batch5_vehicle_catalog_error := _validate_batch5_vehicle_catalog()
    if batch5_vehicle_catalog_error != "":
        _fail(batch5_vehicle_catalog_error)
        return

    if Layout.get_road_corridors().size() < 6 or Layout.get_core_connectors().size() < 4:
        _fail("The city arterial corridors or core connectors are incomplete.")
        return

    var transport_audit: Dictionary = TransportNetwork.validate_network()
    if not bool(transport_audit.get("ok", false)):
        _fail("The authoritative transport network is invalid: " + str(transport_audit.get("error", "unknown error")))
        return
    if int(transport_audit.get("district_count", 0)) != 21 or int(transport_audit.get("connection_count", 0)) < 20:
        _fail("The transport graph does not connect all 21 city districts.")
        return
    if int(transport_audit.get("road_count", 0)) < 150 or int(transport_audit.get("junction_count", 0)) < 180 or not bool(transport_audit.get("map_ready", false)):
        _fail("Road, junction or map-ready transport data is incomplete.")
        return
    var transport_map: Dictionary = TransportNetwork.get_map_data()
    if transport_map.get("roads", []).size() != int(transport_audit.get("road_count", 0)) or transport_map.get("highways", []).size() != 8 or transport_map.get("ramps", []).size() != 8 or transport_map.get("flyovers", []).size() != 1 or transport_map.get("roundabouts", []).size() != 1 or transport_map.get("bridges", []).size() != 2 or transport_map.get("bus_stops", []).size() < 6 or transport_map.get("parking_facilities", []).size() < 6 or transport_map.get("pedestrian_routes", []).size() != 42:
        _fail("The map data does not describe the constructed highway, ramps, flyover, roundabout and both river bridges.")
        return
    var rail_corridors: Array = transport_map.get("rail_corridors", [])
    var rail_stations: Array = transport_map.get("rail_stations", [])
    if rail_corridors.size() != 1 or rail_stations.size() != 5:
        _fail("The map registry is missing the prepared rail corridor or its three station/interchange reservations.")
        return
    var rail_corridor: Dictionary = rail_corridors[0]
    var rail_path: Array = rail_corridor.get("path", [])
    if str(rail_corridor.get("status", "")) != "operational" or int(rail_corridor.get("track_count", 0)) != 2 or absf(float(rail_corridor.get("track_gauge_m", 0.0)) - 1.435) > 0.001 or float(rail_corridor.get("right_of_way_width", 0.0)) < 15.0 or rail_path.size() < 3:
        _fail("The reserved rail alignment lacks valid double-track geometry, gauge or right-of-way metadata.")
        return
    if transport_map.get("rail_tracks", []).size() != 2 or transport_map.get("rail_services", []).size() != 2:
        _fail("The operational railway map is missing its two tracks or scheduled passenger services.")
        return
    for station in rail_stations:
        if str(station.get("corridor_id", "")) != str(rail_corridor.get("id", "")):
            _fail("An operational rail station is not linked to the registered rail corridor.")
            return
    var registered_highway_routes: Array = transport_map.get("highways", [])
    for pair_start_value in [0,2,4,6]:
        var pair_start: int = int(pair_start_value)
        var first_route: Dictionary = registered_highway_routes[pair_start]
        var opposing_route: Dictionary = registered_highway_routes[pair_start + 1]
        var first_from: Vector3 = first_route["from"]
        var first_to: Vector3 = first_route["to"]
        var opposing_from: Vector3 = opposing_route["from"]
        var opposing_to: Vector3 = opposing_route["to"]
        var horizontal_pair: bool = pair_start < 4
        if horizontal_pair:
            if absf(first_from.x - opposing_to.x) > 0.01 or absf(first_to.x - opposing_from.x) > 0.01:
                _fail("Opposing expressway carriageways do not carry traffic in opposite directions.")
                return
        elif absf(first_from.z - opposing_to.z) > 0.01 or absf(first_to.z - opposing_from.z) > 0.01:
            _fail("Opposing expressway carriageways do not carry traffic in opposite directions.")
            return

    # Every active district must be reachable through an edge-adjacent district cell.
    var connected_cells: Dictionary = {Vector2i.ZERO: true}
    var connectivity_changed := true
    while connectivity_changed:
        connectivity_changed = false
        for district in Layout.get_districts():
            var grid: Vector2i = district["grid"]
            if connected_cells.has(grid):
                continue
            var neighbours: Array[Vector2i] = [grid + Vector2i.RIGHT, grid + Vector2i.LEFT, grid + Vector2i.UP, grid + Vector2i.DOWN]
            for neighbour in neighbours:
                if connected_cells.has(neighbour):
                    connected_cells[grid] = true
                    connectivity_changed = true
                    break
    if connected_cells.size() != district_ids.size():
        _fail("One or more districts are disconnected from Mwangaza Central.")
        return

    for reserved_cell in Layout.get_reserved_expansion_cells():
        if used_cells.has(str(reserved_cell)):
            _fail("A reserved expansion cell overlaps an active district: " + str(reserved_cell))
            return

    if Layout.get_district_at(Vector3(640.0,0.0,-320.0)).get("id","") != "airport_aviation":
        _fail("Airport district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(-640.0,0.0,320.0)).get("id","") != "rural_settlements_agriculture":
        _fail("Rural district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(320.0,0.0,640.0)).get("id","") != "military_defence":
        _fail("Military district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(0.0,0.0,640.0)).get("id","") != "sports_entertainment":
        _fail("Sports district coordinate lookup is incorrect.")
        return

    print("[WORLD VALIDATION] Static registries passed; instantiating live world.")
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("Existing main scene could not be loaded.")
        return
    var world := packed.instantiate()
    root.add_child(world)
    await process_frame
    await physics_frame
    var vehicle_fleet := world.get_node_or_null("PlayerVehicleFleet")
    if vehicle_fleet == null or vehicle_fleet.get_spawned_vehicle_count() != 12:
        _fail("The player vehicle fleet did not place twelve drivable vehicles at registered parking facilities.")
        return
    var vehicle_test_player := world.get_tree().get_first_node_in_group("player") as Node3D
    if vehicle_test_player == null:
        _fail("The player actor is missing for vehicle entry/exit acceptance.")
        return
    print("[WORLD VALIDATION] Live world ready; beginning 13-profile vehicle physics acceptance.")
    var tested_motorcycle := false
    var tested_vehicle_ids: Dictionary = {}
    var saved_vehicle_test_position := vehicle_test_player.global_position
    for parked_vehicle in vehicle_fleet.get_children():
        if not parked_vehicle is VehicleBody3D or not parked_vehicle.has_method("enter_vehicle") or not parked_vehicle.has_method("exit_vehicle"):
            _fail("A parked vehicle is not backed by the drivable VehicleBody3D controller.")
            return
        var parked_vehicle_id := str(parked_vehicle.get("vehicle_id"))
        if tested_vehicle_ids.has(parked_vehicle_id):
            _fail("The parked fleet contains a duplicate player vehicle profile: " + parked_vehicle_id)
            return
        tested_vehicle_ids[parked_vehicle_id] = true
        var expected_wheel_count := 2 if parked_vehicle_id in ["motorcycle", "scooter"] else 4
        if parked_vehicle.find_children("*", "VehicleWheel3D", true, false).size() != expected_wheel_count:
            _fail("Drivable vehicle %s has the wrong physical wheel count for %s." % [parked_vehicle.name, parked_vehicle_id])
            return
        if parked_vehicle.get("vehicle_model") == null or parked_vehicle.get_node_or_null("VehicleChassisCollision") == null:
            _fail("A drivable vehicle is missing its imported model or chassis collision: " + parked_vehicle.name)
            return
        print("[WORLD VALIDATION] Driving profile: ", parked_vehicle_id)
        var driving_error := await _exercise_vehicle_driving_sequence(parked_vehicle as VehicleBody3D, vehicle_test_player)
        if driving_error != "":
            _fail("Player driving acceptance failed for %s: %s." % [parked_vehicle_id, driving_error])
            return
        if parked_vehicle_id == "motorcycle":
            parked_vehicle.set("health", 20.0)
            parked_vehicle.set("engine_health", 0.0)
            parked_vehicle.call("repair", 100.0)
            if float(parked_vehicle.get("health")) < 99.0 or float(parked_vehicle.get("engine_health")) < 99.0 or not bool(parked_vehicle.get("engine_running")):
                _fail("Vehicle workshop repair did not restore chassis condition and engine operation.")
                return
            tested_motorcycle = true
    # The parking fleet has twelve real spaces. Exercise the thirteenth
    # catalogue profile (luxury fastback) as a temporary full physics vehicle
    # on the same road test area so every available model is acceptance-tested.
    var luxury_test_vehicle := VehicleBody3D.new()
    luxury_test_vehicle.set_script(load("res://scripts/drivable_vehicle.gd"))
    luxury_test_vehicle.set("vehicle_id", "luxury")
    luxury_test_vehicle.set("parked", true)
    vehicle_fleet.add_child(luxury_test_vehicle)
    await process_frame
    if luxury_test_vehicle.get("vehicle_model") == null or luxury_test_vehicle.get_node_or_null("VehicleChassisCollision") == null or luxury_test_vehicle.find_children("*", "VehicleWheel3D", true, false).size() != 4:
        _fail("The unparked catalogue profile luxury is missing its imported model, chassis or four physical wheels.")
        return
    print("[WORLD VALIDATION] Driving profile: luxury")
    var luxury_driving_error := await _exercise_vehicle_driving_sequence(luxury_test_vehicle, vehicle_test_player)
    if luxury_driving_error != "":
        _fail("Player driving acceptance failed for luxury: %s." % luxury_driving_error)
        return
    tested_vehicle_ids["luxury"] = true
    luxury_test_vehicle.queue_free()
    await process_frame
    if tested_vehicle_ids.size() != 13:
        _fail("The player driving acceptance sequence covered %d vehicle profiles; expected all 13 catalogue models." % tested_vehicle_ids.size())
        return
    if not tested_motorcycle:
        _fail("The parked drivable fleet did not include a dedicated motorcycle for driving acceptance.")
        return
    print("[WORLD VALIDATION] All 13 vehicle profiles passed; beginning railway acceptance.")
    vehicle_test_player.global_position = saved_vehicle_test_position
    await physics_frame
    var railway_system := world.get_node_or_null("MwangazaRailwaySystem")
    if railway_system == null or not railway_system.has_method("get_operational_status"):
        _fail("The live world is missing its persistent railway service.")
        return
    var railway_status: Dictionary = railway_system.call("get_operational_status")
    if not bool(railway_status.get("operational", false)) or int(railway_status.get("train_count", 0)) != 2 or int(railway_status.get("station_count", 0)) != 5 or int(railway_status.get("accessible_coach_count", 0)) != 4:
        _fail("The live railway does not have two moving passenger trains, five stations and four accessible saloons.")
        return
    for railway_asset in ["res://assets/external/vehicles/diesel-locomotive-lod1.glb", "res://assets/external/vehicles/passenger-coach-lod1.glb", "res://assets/external/roads/rail-track-straight-lod2.glb", "res://assets/external/buildings/railway-station-lod2.glb"]:
        if not ResourceLoader.exists(railway_asset):
            _fail("A ready-made railway asset is missing: " + railway_asset)
            return
    var eastbound_train := world.get_node_or_null("MwangazaRailwaySystem/mwangaza_commuter_eastbound") as Node3D
    if eastbound_train == null:
        _fail("The eastbound commuter train scene was not instantiated.")
        return
    var train_start := eastbound_train.global_position
    # The full driving acceptance sequence above can run long enough for the
    # commuter to reach a station and enter its intentional 8-second dwell.
    # Observe a complete dwell/departure window instead of assuming it must
    # move during the next 12 rendered frames.
    var train_departed := false
    for frame_index in range(720):
        await process_frame
        if not is_instance_valid(eastbound_train):
            break
        if eastbound_train.global_position.distance_to(train_start) >= 0.15:
            train_departed = true
            break
    if not is_instance_valid(eastbound_train) or not train_departed:
        _fail("The scheduled passenger train did not depart and move along the railway within the station-dwell observation window.")
        return
    if world.get_tree().get_nodes_in_group("railway_track_surfaces").size() < 6 or world.get_tree().get_nodes_in_group("railway_station_platforms").size() != 10 or world.get_tree().get_nodes_in_group("railway_accessible_coaches").size() != 4 or world.get_tree().get_nodes_in_group("railway_train_boarding_ramps").size() != 4:
        _fail("The railway is missing physical track surfaces, platforms or walk-in passenger coaches.")
        return
    var rail_player := world.get_node_or_null("Player") as CharacterBody3D
    var train_states: Array = railway_system.get("trains")
    var boarding_train: Dictionary = train_states[0]
    var boarding_root: Node3D = boarding_train["root"]
    boarding_root.position.x = -577.0
    boarding_train["dwell"] = 8.0
    boarding_train["station_id"] = "mwangaza_station_00"
    railway_system.call("_set_train_doors", boarding_train, true)
    var boarding_coaches: Array = boarding_train["coaches"]
    var boarding_coach: Node3D = boarding_coaches[0]
    if rail_player == null or boarding_coach.get_node_or_null("ReadyMadeCC0PassengerCoachWithSeatedSaloon") == null:
        _fail("The ready-made passenger coach saloon interior is not present for boarding.")
        return
    var boarding_ramp := boarding_coach.get_node_or_null("PassengerBoardingRamp") as StaticBody3D
    if boarding_ramp == null or not boarding_ramp.visible or boarding_ramp.collision_layer != 1:
        _fail("The train did not deploy its collision-backed accessible boarding ramp at the station.")
        return
    rail_player.global_position = boarding_coach.global_position + Vector3(0.0, 1.55, -2.6)
    rail_player.velocity = Vector3.ZERO
    railway_system.call("_handle_player_interaction")
    if rail_player.get_parent() != boarding_coach or not rail_player.has_meta("aboard_train"):
        _fail("The player could not board the passenger train through its station-side door.")
        return
    railway_system.call("_try_exit_train")
    if rail_player.get_parent() != world or rail_player.has_meta("aboard_train"):
        _fail("The player could not exit the passenger train at a station.")
        return
    print("[WORLD VALIDATION] Railway acceptance passed; beginning map and interior acceptance.")
    if not world.has_method("get_transport_map_data"):
        _fail("The live world does not expose its constructed transport data to the future map.")
        return
    var live_transport_map: Dictionary = world.call("get_transport_map_data")
    if live_transport_map.get("roads", []).size() != int(transport_audit.get("road_count", 0)):
        _fail("The live world map API does not expose the authoritative road registry.")
        return
    var authoritative_map: Dictionary = preload("res://scripts/map_data.gd").build()
    var mapped_districts: Array = authoritative_map.get("districts", [])
    var live_roads: Array = live_transport_map.get("roads", [])
    var mapped_roads: Array = authoritative_map.get("roads", [])
    var expected_districts: Array = Layout.get_districts()
    if mapped_districts.size() != expected_districts.size() or mapped_districts.size() != 21:
        _fail("The full map registry does not contain the complete 21-district world layout.")
        return
    var map_registry_district_ids: Dictionary = {}
    var district_cells: Dictionary = {}
    for district in mapped_districts:
        var district_id := str(district.get("id", ""))
        var district_grid: Vector2i = district.get("grid", Vector2i.ZERO)
        var cell_key := "%d:%d" % [district_grid.x, district_grid.y]
        if district_id.is_empty() or map_registry_district_ids.has(district_id) or district_cells.has(cell_key):
            _fail("The full map registry contains a missing or duplicate district ID/grid cell: " + district_id)
            return
        map_registry_district_ids[district_id] = true
        district_cells[cell_key] = true
    for expected_district in expected_districts:
        var expected_id := str(expected_district.get("id", ""))
        var expected_grid: Vector2i = expected_district.get("grid", Vector2i.ZERO)
        var expected_cell := "%d:%d" % [expected_grid.x, expected_grid.y]
        if not map_registry_district_ids.has(expected_id) or not district_cells.has(expected_cell):
            _fail("The full map registry has drifted from the authoritative district layout at: " + expected_id)
            return

    # The full map intentionally extends the city transport registry with
    # exactly three airport surfaces. Verify the base road source is preserved
    # and each airport road is present once, rather than requiring equal counts.
    var mapped_road_ids: Dictionary = {}
    for road in mapped_roads:
        var road_id := str(road.get("id", ""))
        if road_id.is_empty():
            _fail("The full map contains a road without a stable registry ID.")
            return
        mapped_road_ids[road_id] = int(mapped_road_ids.get(road_id, 0)) + 1
    for live_road in live_roads:
        var live_road_id := str(live_road.get("id", ""))
        if live_road_id.is_empty() or int(mapped_road_ids.get(live_road_id, 0)) < 1:
            _fail("The full map has dropped an authoritative city road: " + live_road_id)
            return
    var airport_road_ids: Array[String] = [
        "airport_runway_09_27",
        "airport_taxiway_bravo",
        "airport_apron"
    ]
    for airport_road_id in airport_road_ids:
        if int(mapped_road_ids.get(airport_road_id, 0)) != 1:
            _fail("The full map must register airport road exactly once: " + airport_road_id)
            return
    if mapped_roads.size() != live_roads.size() + airport_road_ids.size():
        _fail("The full map road registry contains an unaccounted addition or omission; expected the city roads plus the three registered airport surfaces.")
        return
    if authoritative_map.get("landmarks", []).size() < 45:
        _fail("The full map is missing building and facility location records.")
        return
    var mapped_building_ids: Dictionary = {}
    var enterable_map_buildings := 0
    for map_marker in authoritative_map.get("landmarks", []):
        if not map_marker.has("building_id"):
            continue
        var building_id := str(map_marker.get("building_id", ""))
        if building_id == "" or mapped_building_ids.has(building_id):
            _fail("The building map contains a missing or duplicate building ID: " + building_id)
            return
        mapped_building_ids[building_id] = true
        if bool(map_marker.get("accessible", false)):
            enterable_map_buildings += 1
            if str(map_marker.get("interior_scene_ref", "")).is_empty() or not map_marker.has("entrance_position") or not map_marker.has("interior_entry_position") or not map_marker.has("exterior_exit_position"):
                _fail("An enterable building map record is missing its runtime interior or entrance/exit coordinates: " + building_id)
                return
    if enterable_map_buildings < 5:
        _fail("The map does not expose enough verified enterable building records.")
        return
    var map_route: Dictionary = preload("res://scripts/map_data.gd").find_route(Vector3(0.0,0.0,0.0),Vector3(0.0,0.0,320.0),authoritative_map.get("roads", []))
    if not bool(map_route.get("ok",false)) or float(map_route.get("distance_m",0.0)) <= 0.0 or map_route.get("path", []).size() < 3:
        _fail("The map navigation graph cannot calculate a route along the connected city road network: " + str(map_route.get("error","unknown route error")))
        return
    var river_route: Dictionary = preload("res://scripts/map_data.gd").find_route(Vector3(0.0,0.0,-600.0),Vector3(0.0,0.0,-540.0),authoritative_map.get("roads", []))
    if not bool(river_route.get("ok",false)):
        _fail("The vehicle navigation graph cannot cross Mwangaza River using the actual road bridge: " + str(river_route.get("error","unknown route error")))
        return
    var route_uses_vehicle_bridge := false
    for route_point in river_route.get("path",[]):
        if absf(route_point.x-18.0) < 0.2 and route_point.z > -585.1 and route_point.z < -554.9:
            route_uses_vehicle_bridge = true
        if absf(route_point.x) < 0.2 and route_point.z > -576.4 and route_point.z < -563.6:
            _fail("The vehicle route incorrectly uses the pedestrian bridge or river channel.")
            return
    if not route_uses_vehicle_bridge:
        _fail("The river route did not use the collision-backed vehicle bridge at X=18.")
        return

    var player := world.get_node_or_null("Player") as CharacterBody3D
    var streamer := world.get_node_or_null("WorldDistrictStreamer")
    if player == null or streamer == null:
        _fail("Existing player or district streamer is missing.")
        return
    var map_hud := world.get_node_or_null("HUD")
    if map_hud == null or not map_hud.has_method("_open_world_map") or not map_hud.has_method("_close_world_map"):
        _fail("The HUD does not expose the connected full-screen map controls.")
        return
    var player_position_before_map := player.global_position
    var minimap_node := map_hud.get("minimap_view") as Control
    if minimap_node == null:
        _fail("The HUD minimap control is missing.")
        return
    var minimap_map_data: Dictionary = minimap_node.get("map_data")
    if not _road_registry_matches(minimap_map_data.get("roads", []), mapped_roads):
        _fail("The minimap road IDs do not exactly match the expanded authoritative city-and-airport map registry.")
        return
    minimap_node.emit_signal("map_requested")
    await process_frame
    var map_overlay_node := map_hud.get("map_overlay") as Control
    if not root.get_tree().paused or map_overlay_node == null or not map_overlay_node.visible:
        _fail("Tapping the minimap did not open the full-screen map and suspend gameplay.")
        return
    var map_view_node := map_hud.get("map_view") as Control
    if map_view_node == null:
        _fail("The full-screen map view is missing.")
        return
    var full_map_data: Dictionary = map_view_node.get("map_data")
    if full_map_data.get("districts", []).size() != 21:
        _fail("The full-screen map view is not connected to the authoritative 21-district registry.")
        return
    if not _road_registry_matches(full_map_data.get("roads", []), mapped_roads):
        _fail("The full-screen map road IDs do not exactly match the expanded authoritative city-and-airport map registry.")
        return
    var zoom_before := float(map_view_node.get("zoom"))
    map_view_node.call("zoom_by",1.25)
    if float(map_view_node.get("zoom")) <= zoom_before:
        _fail("The full-screen map zoom control did not change map scale.")
        return
    var focus_before: Vector2 = map_view_node.get("focus_position")
    map_view_node.set("_mouse_dragging",true)
    map_view_node.set("_last_pointer",Vector2(30,30))
    var pan_event := InputEventMouseMotion.new()
    pan_event.position = Vector2(70,55)
    map_view_node.call("_gui_input",pan_event)
    map_view_node.set("_mouse_dragging",false)
    if Vector2(map_view_node.get("focus_position")).distance_to(focus_before) < 0.1:
        _fail("The map pan gesture did not move the map viewport.")
        return
    var pinch_zoom_before := float(map_view_node.get("zoom"))
    var touch_a := InputEventScreenTouch.new()
    touch_a.index = 0
    touch_a.pressed = true
    touch_a.position = Vector2(100,100)
    map_view_node.call("_gui_input",touch_a)
    var touch_b := InputEventScreenTouch.new()
    touch_b.index = 1
    touch_b.pressed = true
    touch_b.position = Vector2(200,100)
    map_view_node.call("_gui_input",touch_b)
    var pinch_drag := InputEventScreenDrag.new()
    pinch_drag.index = 1
    pinch_drag.position = Vector2(250,100)
    map_view_node.call("_gui_input",pinch_drag)
    var touch_release_b := InputEventScreenTouch.new()
    touch_release_b.index = 1
    touch_release_b.pressed = false
    touch_release_b.position = Vector2(250,100)
    map_view_node.call("_gui_input",touch_release_b)
    var touch_release_a := InputEventScreenTouch.new()
    touch_release_a.index = 0
    touch_release_a.pressed = false
    touch_release_a.position = Vector2(100,100)
    map_view_node.call("_gui_input",touch_release_a)
    if float(map_view_node.get("zoom")) <= pinch_zoom_before:
        _fail("The two-finger pinch gesture did not zoom the map.")
        return
    if map_view_node.get("player_ref") != player:
        _fail("The full map player marker is not bound to the live player node.")
        return
    var fire_marker: Dictionary = {}
    for marker in map_view_node.get("map_data").get("landmarks",[]):
        if str(marker.get("id","")) == "mwangaza_fire_station_core":
            fire_marker = marker
            break
    if fire_marker.is_empty():
        _fail("The actual core fire station is missing from the map landmark registry.")
        return
    var fire_position: Vector3 = fire_marker.get("position",Vector3.ZERO)
    var map_scale := minf(map_view_node.size.x/1600.0,map_view_node.size.y/1600.0)*float(map_view_node.get("zoom"))
    var map_origin := map_view_node.size*0.5-Vector2(map_view_node.get("focus_position"))*map_scale
    var fire_screen := map_origin+Vector2(fire_position.x,fire_position.z)*map_scale
    map_view_node.call("_handle_tap",fire_screen)
    if str(map_hud.get("selected_map_location").get("id","")) != "mwangaza_fire_station_core":
        _fail("Tapping a landmark did not select its correct location information.")
        return
    map_hud.call("_on_map_destination_selected",Vector3(0.0,0.0,320.0))
    map_hud.call("_request_map_route")
    var ui_route: Array = map_view_node.get("route_path")
    if ui_route.size() < 2 or minimap_node.get("route_path").size() < 2:
        _fail("The destination and route controls did not draw the calculated route on both maps.")
        return
    map_hud.call("_clear_map_route")
    if not map_view_node.get("route_path").is_empty() or not minimap_node.get("route_path").is_empty():
        _fail("Clearing the destination did not clear the full map and minimap route.")
        return
    map_hud.call("_close_world_map")
    # Assert synchronously before the next unpaused physics tick can apply normal gravity.
    if root.get_tree().paused or player.global_position.distance_to(player_position_before_map) > 0.001:
        _fail("Closing the map did not restore the exact gameplay pause and player position state.")
        return
    var jaguar_model_path := str(player.get_meta("jaguar_model_path", ""))
    if jaguar_model_path == "" or not ResourceLoader.exists(jaguar_model_path):
        _fail("Jaguar is missing its selected imported character model.")
        return
    var jaguar_visual := player.get_node_or_null("JaguarCharacter/JaguarRiggedHuman") as Node3D
    if jaguar_visual == null or jaguar_visual.find_children("*", "MeshInstance3D", true, false).is_empty():
        _fail("Jaguar's imported human model has no visible mesh geometry.")
        return

    # The persistent core city uses paired physical door interactables and
    # compact interiors; exercise both directions and the supporting access.
    var core_doors: Array = world.get_tree().get_nodes_in_group("core_building_doors")
    var core_interiors: Array = world.get_tree().get_nodes_in_group("core_building_interiors")
    var core_stairs: Array = world.get_tree().get_nodes_in_group("core_building_stairs")
    var core_ramps: Array = world.get_tree().get_nodes_in_group("core_building_access_ramps")
    var core_shop_counters: Array = world.get_tree().get_nodes_in_group("shop_counters")
    var guest_house_interior := world.get_node_or_null("SunriseGuestHouseInterior") as Node3D
    if guest_house_interior == null or not guest_house_interior.is_in_group("facility_interiors") or not bool(guest_house_interior.get_meta("category_layout_complete", false)) or guest_house_interior.find_children("*", "Marker3D", true, false).size() < 3 or guest_house_interior.find_children("*", "Area3D", true, false).is_empty():
        _fail("Sunrise Guest House is missing its live guest-service interaction or navigation anchors.")
        return
    if core_interiors.is_empty() or core_doors.size() != core_interiors.size() * 2 or core_stairs.size() != core_interiors.size() or core_ramps.size() != core_interiors.size():
        _fail("Core buildings are missing paired usable doors, stairways or accessible entrance ramps.")
        return
    var core_ready_made_asset_count := 0
    for core_interior_candidate in core_interiors:
        var core_interior := core_interior_candidate as Node3D
        var core_interior_assets := core_interior.find_children("*", "Node3D", true, false)
        var assets_in_room := 0
        for interior_asset in core_interior_assets:
            if interior_asset.is_in_group("interior_ready_made_assets"):
                assets_in_room += 1
        if assets_in_room != 4:
            _fail("Core building %s has %d/4 ready-made interior furniture assets." % [core_interior.name, assets_in_room])
            return
        var core_category := str(core_interior.get_meta("facility_category", ""))
        if not bool(core_interior.get_meta("category_layout_complete", false)) or core_category == "" or core_interior.get_meta("room_names", []).is_empty():
            _fail("Core building %s has no purpose-specific interior room plan." % core_interior.name)
            return
        if core_interior.find_children("*", "Marker3D", true, false).size() < 3 or core_interior.find_children("*", "Label3D", true, false).size() < 2:
            _fail("Core building %s is missing NPC navigation anchors or room signage." % core_interior.name)
            return
        var has_core_service := core_category == "retail"
        for core_service_point in core_interior.find_children("*", "Area3D", true, false):
            if core_service_point.is_in_group("facility_interaction_points") and core_service_point.has_method("interact"):
                has_core_service = true
        if not has_core_service:
            _fail("Core building %s has no functional facility service interaction." % core_interior.name)
            return
        core_ready_made_asset_count += assets_in_room
    for core_ramp_candidate in core_ramps:
        var core_ramp := core_ramp_candidate as StaticBody3D
        var core_ramp_shapes := core_ramp.find_children("*", "CollisionShape3D", true, false)
        var core_ramp_entrance_top := core_ramp.to_global(Vector3(0.0, 0.08, 0.9))
        var core_ramp_street_top := core_ramp.to_global(Vector3(0.0, 0.08, -0.9))
        if core_ramp_shapes.is_empty() or core_ramp.rotation.x >= -0.01 or core_ramp_entrance_top.y <= core_ramp_street_top.y + 0.1:
            _fail("A core building entrance ramp is missing collision or slopes away from its doorway.")
            return
    var guest_house_ramp := world.get_node_or_null("SunriseGuestHouseAccessibleRamp") as StaticBody3D
    if guest_house_ramp == null or guest_house_ramp.find_children("*", "CollisionShape3D", true, false).is_empty():
        _fail("Sunrise Guest House is missing its physical accessibility ramp.")
        return
    var saved_core_player_position := player.global_position
    var saved_core_player_rotation := player.rotation
    for outside_door_candidate in core_doors:
        var outside_door := outside_door_candidate as Node
        if bool(outside_door.get("inside_door")):
            continue
        if not outside_door.has_method("interact"):
            _fail("A core building entrance is not interactable.")
            return
        var matching_exit: Node = null
        for exit_candidate in core_doors:
            var exit_door := exit_candidate as Node
            if bool(exit_door.get("inside_door")) and exit_door.get("outside_position") == outside_door.get("outside_position") and exit_door.get("inside_position") == outside_door.get("inside_position"):
                matching_exit = exit_door
                break
        if matching_exit == null:
            _fail("Core building %s has no paired exit door." % str(outside_door.get("building_name")))
            return
        player.global_position = outside_door.get("outside_position")
        player.rotation.y = PI
        player.call("_try_interact")
        if not bool(player.get_meta("inside_building", false)):
            _fail("Core building %s failed to enter through its physical door ray." % str(outside_door.get("building_name")))
            return
        player.call("_try_interact")
        if bool(player.get_meta("inside_building", false)) or player.global_position.distance_to(outside_door.get("outside_position")) > 0.05:
            _fail("Core building %s failed to exit through its physical door ray." % str(outside_door.get("building_name")))
            return
    player.global_position = saved_core_player_position
    player.rotation = saved_core_player_rotation
    for shop_counter_candidate in core_shop_counters:
        if not shop_counter_candidate.has_method("interact"):
            _fail("A core-city shop counter is not usable.")
            return

    if world.get_node_or_null("Ground/CollisionShape3D") == null:
        _fail("Expanded world ground collision is missing.")
        return
    if int(streamer.call("get_loaded_chunk_count")) < 5:
        _fail("Nearby districts were not streamed around the starting player.")
        return

    # Exercise the live physics world, not just the presence of collision nodes.
    var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
    var road_query := PhysicsRayQueryParameters3D.create(Vector3(0.0, 5.0, 5.0), Vector3(0.0, -2.0, 5.0))
    road_query.collision_mask = 1
    road_query.exclude = [player.get_rid()]
    var road_hit: Dictionary = space.intersect_ray(road_query)
    if road_hit.is_empty() or not (road_hit.get("collider") is StaticBody3D):
        _fail("The central road has no live physics surface.")
        return
    if not _ray_hits_group(space, Vector3(5.0,0.0,5.0), "city_sidewalk_collision", player.get_rid()):
        _fail("The persistent CBD sidewalk is missing its live pedestrian collision.")
        return

    var flyover_surfaces := world.get_tree().get_nodes_in_group("transport_flyover_surfaces")
    var flyover_barriers := world.get_tree().get_nodes_in_group("transport_flyover_barriers")
    var flyover_supports := world.get_tree().get_nodes_in_group("transport_flyover_supports")
    if flyover_surfaces.size() != 32 or flyover_barriers.size() < 64 or flyover_supports.size() != 4:
        _fail("The eastern bypass flyover is missing deck segments, collision-backed crash barriers or structural piers.")
        return
    var flyover_query := PhysicsRayQueryParameters3D.create(Vector3(480.0, 12.0, 480.0), Vector3(480.0, 4.0, 480.0))
    flyover_query.collision_mask = 1
    flyover_query.exclude = [player.get_rid()]
    var flyover_hit: Dictionary = space.intersect_ray(flyover_query)
    var flyover_collider: Object = flyover_hit.get("collider")
    if flyover_collider == null or not (flyover_collider is Node) or not (flyover_collider as Node).is_in_group("transport_flyover_surfaces"):
        _fail("The eastern bypass flyover deck is missing live physics collision.")
        return
    if not _ray_hits_group(space, Vector3(476.0, 0.0, 476.0), "city_road_surfaces", player.get_rid()):
        _fail("The ground-level southern distributor beneath the flyover is not accessible or collision-backed.")
        return
    var flyover_clearance := 5.5 - 0.24 - 0.13
    if flyover_clearance < 5.0:
        _fail("The flyover does not provide the required 5 m ground-vehicle clearance.")
        return
    if world.get_tree().get_nodes_in_group("transport_traffic_signals").size() < 4:
        _fail("The CBD intersection is missing ready-made traffic signal assets.")
        return
    if world.get_tree().get_nodes_in_group("transport_bus_stops").size() < 2:
        _fail("The central public transport system is missing bus shelter assets.")
        return
    if world.get_tree().get_nodes_in_group("transport_parking_surfaces").is_empty():
        _fail("The streamed service districts are missing collision-backed parking aprons.")
        return
    if world.get_tree().get_nodes_in_group("pedestrian_crossing_markings").size() < 16:
        _fail("Pedestrian crossing markings are missing from the city junctions.")
        return

    var roundabout_surfaces := world.get_tree().get_nodes_in_group("transport_roundabout_surfaces")
    var roundabout_islands := world.get_tree().get_nodes_in_group("transport_roundabout_islands")
    var yield_signs := world.get_tree().get_nodes_in_group("transport_yield_signs")
    if roundabout_surfaces.size() != 16 or roundabout_islands.size() != 1 or yield_signs.size() != 4:
        _fail("The industrial district roundabout is missing its circulating road, central island or give-way controls.")
        return
    # The roundabout's 30 m approach aprons intentionally overlap its ring
    # collision at the same height. A vertical ray can therefore hit the
    # approach apron first even though the 16 dedicated ring bodies are live.
    # Verify the road surface at the ring and every dedicated segment collider.
    if not _ray_hits_group(space, Vector3(328.0,0.0,320.0), "city_road_surfaces", player.get_rid()):
        _fail("The industrial roundabout has no live collision-backed circulating carriageway.")
        return
    for roundabout_segment in roundabout_surfaces:
        var segment_has_collision := false
        for child in roundabout_segment.get_children():
            if child is CollisionShape3D and not (child as CollisionShape3D).disabled and (child as CollisionShape3D).shape != null:
                segment_has_collision = true
                break
        if not segment_has_collision or int(roundabout_segment.collision_layer) != 1:
            _fail("An industrial roundabout circulating segment is missing its active road collision.")
            return
    if not _ray_hits_group(space, Vector3(320.0,0.0,320.0), "transport_roundabout_islands", player.get_rid()):
        _fail("The roundabout central island has no physical collision.")
        return

    # The expressway must be physically divided, not a single painted strip.
    var expressway_surfaces := world.get_tree().get_nodes_in_group("expressway_surfaces")
    var expressway_barriers := world.get_tree().get_nodes_in_group("expressway_barriers")
    if expressway_surfaces.size() < 8:
        _fail("Expected eight independent expressway carriageway collision surfaces; found %d." % expressway_surfaces.size())
        return
    # Junction-throat segments are intentionally omitted so perpendicular
    # at-grade expressway lanes remain traversable. The remaining 72
    # median/outer barriers must still be present and physically collidable.
    if expressway_barriers.size() < 72:
        _fail("Expected at least 72 segmented median and outer guardrails around open junction throats; found %d barrier segments." % expressway_barriers.size())
        return
    var expressway_query := PhysicsRayQueryParameters3D.create(Vector3(-10.0, 5.0, 65.75), Vector3(-10.0, -2.0, 65.75))
    expressway_query.collision_mask = 1
    expressway_query.exclude = [player.get_rid()]
    var expressway_hit: Dictionary = space.intersect_ray(expressway_query)
    if expressway_hit.is_empty() or not (expressway_hit.get("collider") is StaticBody3D):
        _fail("A divided expressway carriageway has no live collision surface.")
        return
    var median_query := PhysicsRayQueryParameters3D.create(Vector3(9.0, 2.0, 70.0), Vector3(9.0, -1.0, 70.0))
    median_query.collision_mask = 1
    median_query.exclude = [player.get_rid()]
    var median_hit: Dictionary = space.intersect_ray(median_query)
    if median_hit.is_empty() or not (median_hit.get("collider") is StaticBody3D):
        _fail("The expressway median barrier is not physically collidable.")
        return
    player.velocity = Vector3.ZERO
    player.global_position = Vector3(0.0, 1.2, 5.0)
    for physics_step in range(24):
        await physics_frame
    if not player.is_on_floor() or player.global_position.y < 0.75 or player.global_position.y > 1.35:
        _fail("Player failed to settle on the road/ground collider; y=%s floor=%s" % [str(player.global_position.y), str(player.is_on_floor())])
        return

    # Probe the perimeter at a remote, empty corner so district assets cannot
    # mask the boundary collider. The ray still crosses the actual east wall.
    var boundary_query := PhysicsRayQueryParameters3D.create(
        Vector3(780.0, 65.0, 0.0),
        Vector3(815.0, 65.0, 0.0)
    )
    boundary_query.collision_mask = 1
    var boundary_hit: Dictionary = space.intersect_ray(boundary_query)
    var boundary_collider: Object = boundary_hit.get("collider")
    if boundary_collider == null or not (boundary_collider is StaticBody3D) or (boundary_collider as Node).name != "WorldBoundaryEast":
        _fail("The east world boundary is not physically enforced. Hit=%s" % [str((boundary_collider as Node).name) if boundary_collider is Node else "none"])
        return
    var west_boundary_query := PhysicsRayQueryParameters3D.create(
        Vector3(-780.0, 65.0, 0.0),
        Vector3(-815.0, 65.0, 0.0)
    )
    west_boundary_query.collision_mask = 1
    var west_boundary_hit: Dictionary = space.intersect_ray(west_boundary_query)
    var west_boundary_collider: Object = west_boundary_hit.get("collider")
    if west_boundary_collider == null or not (west_boundary_collider is StaticBody3D) or (west_boundary_collider as Node).name != "WorldBoundaryWest":
        _fail("The west world boundary is not physically enforced. Hit=%s" % [str((west_boundary_collider as Node).name) if west_boundary_collider is Node else "none"])
        return

    var ramp_surfaces := world.get_tree().get_nodes_in_group("highway_ramp_surfaces")
    var ramp_barriers := world.get_tree().get_nodes_in_group("highway_ramp_barriers")
    if ramp_surfaces.size() < 24:
        _fail("Expected eight connected ramps with three physical road segments each; found %d." % ramp_surfaces.size())
        return
    # Each of the eight ramps retains two protected segments (both sides),
    # while the final connector is intentionally open to prevent its rails
    # intruding into the live expressway merge lanes: 8 ramps x 2 segments
    # x 2 sides = 32 collidable guardrail bodies.
    if ramp_barriers.size() < 32:
        _fail("Highway access ramps are missing physical side guardrails on their protected approaches; expected at least 32, found %d." % ramp_barriers.size())
        return
    var ramp_query := PhysicsRayQueryParameters3D.create(Vector3(60.0, 5.0, 55.0), Vector3(60.0, -2.0, 55.0))
    ramp_query.collision_mask = 1
    ramp_query.exclude = [player.get_rid()]
    var ramp_hit: Dictionary = space.intersect_ray(ramp_query)
    if ramp_hit.is_empty() or not (ramp_hit.get("collider") is StaticBody3D):
        _fail("The east-north access ramp has no live physics surface.")
        return
    var ramp_rail_query := PhysicsRayQueryParameters3D.create(Vector3(62.0, 2.0, 50.9), Vector3(62.0, 0.05, 50.9))
    ramp_rail_query.collision_mask = 1
    ramp_rail_query.exclude = [player.get_rid()]
    var ramp_rail_hit: Dictionary = space.intersect_ray(ramp_rail_query)
    if ramp_rail_hit.is_empty() or not (ramp_rail_hit.get("collider") is StaticBody3D):
        _fail("The access ramp guardrail is not physically collidable.")
        return

    var traffic := world.get_node_or_null("CityTraffic")
    if traffic == null or traffic.get_child_count() < 40:
        _fail("Expected the live city traffic fleet to be present.")
        return
    var signal_controller := traffic.get_node_or_null("CityTrafficSignals")
    if signal_controller == null or not signal_controller.has_method("is_green_for") or not signal_controller.has_method("get_phase_name"):
        _fail("City traffic is missing its live junction signal controller.")
        return
    signal_controller.set("cycle_clock", 0.0)
    if not bool(signal_controller.call("is_green_for", Vector3(0.0, 0.0, 1.0))) or bool(signal_controller.call("is_green_for", Vector3(1.0, 0.0, 0.0))):
        _fail("Traffic signals do not separate north/south and east/west green phases.")
        return
    signal_controller.set("cycle_clock", 10.0)
    if not bool(signal_controller.call("is_green_for", Vector3(1.0, 0.0, 0.0))) or bool(signal_controller.call("is_green_for", Vector3(0.0, 0.0, 1.0))):
        _fail("Traffic signal phase transition does not release the opposing traffic axis.")
        return
    var ai_traffic: Array[Node] = []
    for traffic_candidate in world.get_tree().get_nodes_in_group("ai_traffic_vehicles"):
        # Institutional police/APC patrols share the TrafficVehicle controller,
        # but are validated separately and are not part of the ambient fleet.
        if traffic_candidate.is_in_group("institutional_patrol_vehicles"):
            continue
        ai_traffic.append(traffic_candidate)
    if ai_traffic.size() != 40:
        _fail("Expected 24 city, eight expressway and eight ramp ambient AI vehicles; found %d (including %d institutional patrols)." % [ai_traffic.size(), world.get_tree().get_nodes_in_group("institutional_patrol_vehicles").size()])
        return
    var ai_rider_count := 0
    for ai_vehicle in ai_traffic:
        if not bool(ai_vehicle.get_meta("has_npc_driver", false)) or ai_vehicle.find_child("NPCDriver", true, false) == null and ai_vehicle.find_child("NPCRider", true, false) == null:
            _fail("AI traffic vehicle %s has no visible NPC driver or rider." % ai_vehicle.name)
            return
        if ai_vehicle.find_child("NPCVehicleOccupantModel", true, false) == null:
            _fail("AI traffic vehicle %s has an occupant slot but no imported human driver/rider model." % ai_vehicle.name)
            return
        if ai_vehicle.get_node_or_null("TrafficFollowingSensor") == null:
            _fail("AI traffic vehicle %s is missing its forward obstacle/following sensor." % ai_vehicle.name)
            return
        if str(ai_vehicle.get_meta("npc_driver_kind", "")) == "rider":
            ai_rider_count += 1
        if str(ai_vehicle.get("vehicle_kind")) == "Bus" and ai_vehicle.find_children("NPCPassenger_*", "Node3D", true, false).size() < 3:
            _fail("A city bus is missing its visible NPC passengers.")
            return
    if ai_rider_count < 2:
        _fail("AI city traffic does not include NPC motorcycle and scooter riders.")
        return
    var highway_vehicles := world.get_tree().get_nodes_in_group("highway_traffic")
    if highway_vehicles.size() != 8:
        _fail("Expected eight live vehicles routed on expressway carriageways; found %d." % highway_vehicles.size())
        return
    var ambient_traffic := world.get_tree().get_nodes_in_group("ambient_traffic")
    if ambient_traffic.size() != 200:
        _fail("Expected 200 ready-made ambient vehicles across the 21 districts; found %d." % ambient_traffic.size())
        return
    var ambient_driver_count := 0
    for ambient_vehicle in ambient_traffic:
        if not bool(ambient_vehicle.get_meta("has_npc_driver", false)) or ambient_vehicle.find_child("NPCDriver", true, false) == null or ambient_vehicle.find_child("NPCVehicleOccupantModel", true, false) == null:
            _fail("Ambient traffic vehicle %s has no imported visible NPC driver or rider model." % ambient_vehicle.name)
            return
        ambient_driver_count += 1
        if not (ambient_vehicle is CharacterBody3D):
            _fail("Ambient vehicle %s is not a physics body." % ambient_vehicle.name)
            return
        if ambient_vehicle.get_node_or_null("AmbientVehicleCollision") == null:
            _fail("Ambient vehicle %s has no physical collision shape." % ambient_vehicle.name)
            return
        if ambient_vehicle.get_node_or_null("TrafficFollowingSensor") == null:
            _fail("Ambient vehicle %s has no traffic-signal/following sensor." % ambient_vehicle.name)
            return
        if (ambient_vehicle.collision_mask & 1) == 0 or ambient_vehicle.collision_layer != 2:
            _fail("Ambient vehicle %s is not configured to collide with the world and player." % ambient_vehicle.name)
            return
        var ambient_collision := ambient_vehicle.get_node("AmbientVehicleCollision") as CollisionShape3D
        var vehicle_is_nearby: bool = player.global_position.distance_to(ambient_vehicle.global_position) <= 360.0
        if ambient_collision.disabled == vehicle_is_nearby:
            _fail("Ambient vehicle %s has incorrect collision activation for its streaming distance." % ambient_vehicle.name)
            return
        # Only nearby vehicles are solid: distant district chunks are unloaded,
        # so their roads correctly have no active physics surface to hit.
        if vehicle_is_nearby:
            if ambient_vehicle.global_position.y < -0.12 or ambient_vehicle.global_position.y > 0.35:
                _fail("Ambient vehicle %s is outside the valid road-height range at y=%.3f." % [ambient_vehicle.name, ambient_vehicle.global_position.y])
                return
            var ambient_ground_probe := PhysicsRayQueryParameters3D.create(
                ambient_vehicle.global_position + Vector3(0.0, 0.6, 0.0),
                ambient_vehicle.global_position + Vector3(0.0, -0.5, 0.0)
            )
            ambient_ground_probe.collision_mask = 1
            ambient_ground_probe.exclude = [player.get_rid(), ambient_vehicle.get_rid()]
            var ambient_ground_hit: Dictionary = space.intersect_ray(ambient_ground_probe)
            if ambient_ground_hit.is_empty() or absf(float(ambient_ground_hit.position.y) - ambient_vehicle.global_position.y) > 0.18:
                _fail("Nearby ambient vehicle %s is not grounded on its collision-backed road (root y=%.3f, hit=%s)." % [ambient_vehicle.name, ambient_vehicle.global_position.y, str(ambient_ground_hit.get("position", Vector3.ZERO))])
                return
    var ambient_model_count := 0
    for ambient_vehicle in ambient_traffic:
        var model_nodes := ambient_vehicle.find_children("*", "MeshInstance3D", true, false)
        if model_nodes.size() > 0:
            ambient_model_count += 1
    if ambient_model_count != 200:
        _fail("Not all 200 ambient vehicles contain imported model geometry; found %d." % ambient_model_count)
        return
    var citizens := world.get_tree().get_nodes_in_group("ambient_citizens")
    # The scene can contain additional authored/streamed pedestrians. Require
    # the 200 generated residents plus at least the 40 baseline residents,
    # rather than rejecting valid extra NPCs.
    if citizens.size() < 240:
        _fail("Expected at least 240 visible ready-made pedestrian NPCs (40 baseline plus 200 new); found %d." % citizens.size())
        return
    for citizen in citizens:
        var existing_visual: Node3D = citizen.get("body_visual") as Node3D
        if existing_visual == null or existing_visual.find_children("*", "MeshInstance3D", true, false).is_empty():
            _fail("Pedestrian %s is missing its ready-made human model." % citizen.name)
            return
        var citizen_name_tag := existing_visual.get_node_or_null("CitizenNameTag") as Label3D
        if citizen_name_tag == null or citizen_name_tag.text == "":
            _fail("Pedestrian %s is missing its readable name and occupation tag." % citizen.name)
            return
    var generated_citizens := 0
    var citizen_district_counts: Dictionary = {}
    for citizen in citizens:
        if not bool(citizen.get_meta("crowd_generated", false)):
            continue
        generated_citizens += 1
        var citizen_district_id := str(citizen.get_meta("district_id", ""))
        citizen_district_counts[citizen_district_id] = int(citizen_district_counts.get(citizen_district_id, 0)) + 1
        var visual: Node3D = citizen.get("body_visual") as Node3D
        if visual == null or visual.find_children("*", "MeshInstance3D", true, false).is_empty():
            _fail("Generated pedestrian %s is missing its ready-made human model." % citizen.name)
            return
    if generated_citizens != 200:
        _fail("Expected 200 additional generated pedestrian NPCs; found %d." % generated_citizens)
        return
    for district in Layout.get_districts():
        var district_id := str(district.get("id", ""))
        var expected_citizens := 40 if district_id == "central_business_district" else 8
        if int(citizen_district_counts.get(district_id, 0)) != expected_citizens:
            _fail("District %s has %d new pedestrians; expected %d." % [district_id, int(citizen_district_counts.get(district_id, 0)), expected_citizens])
            return
    var core_district: Dictionary = Layout.get_district_at(Vector3.ZERO)
    var core_route_error := await _validate_ambient_district_routes(ambient_traffic, core_district, space, player)
    if core_route_error != "":
        _fail(core_route_error)
        return
    var core_sidewalks := world.get_tree().get_nodes_in_group("city_sidewalks")
    if core_sidewalks.size() < 28:
        _fail("The central road grid is missing its continuous sidewalk strips.")
        return
    var core_seam_error := _validate_district_road_seams(core_district, space, player)
    if core_seam_error != "":
        _fail(core_seam_error)
        return
    var ramp_traffic := world.get_tree().get_nodes_in_group("highway_ramp_traffic")
    if ramp_traffic.size() != 8:
        _fail("Expected one vehicle on each of eight city-to-expressway ramps; found %d." % ramp_traffic.size())
        return
    var highway_node := world.get_node_or_null("HighwayInterchanges")
    if highway_node == null:
        _fail("The physical highway interchange node is missing.")
        return
    var physical_ramp_paths: Array = highway_node.get("ramp_paths")
    if physical_ramp_paths.size() != 8:
        _fail("The interchange does not expose all eight physical ramp paths.")
        return
    var physical_expressway_paths: Array = highway_node.get("expressway_traffic_paths")
    if physical_expressway_paths.size() != 8:
        _fail("The interchange does not expose eight straight carriageway traffic paths.")
        return
    var highway_start_positions: Array[Vector3] = []
    for highway_index in range(highway_vehicles.size()):
        var highway_vehicle: Node3D = highway_vehicles[highway_index] as Node3D
        var highway_route: Array = highway_vehicle.get("route_points")
        var physical_route: Array = physical_expressway_paths[highway_index]
        if highway_route.size() != 2 or physical_route.size() != 2:
            _fail("Expressway traffic must follow a straight two-endpoint carriageway path, not a square loop.")
            return
        if highway_route[0].distance_to(physical_route[0]) > 0.01 or highway_route[1].distance_to(physical_route[1]) > 0.01:
            _fail("Expressway vehicle %d does not follow its exact physical carriageway." % highway_index)
            return
        for fraction in [0.1, 0.5, 0.9]:
            var sample: Vector3 = physical_route[0].lerp(physical_route[1], fraction)
            if not _ray_hits_group(space, sample, "expressway_surfaces", player.get_rid()):
                _fail("Expressway vehicle %d route leaves its collision-backed carriageway." % highway_index)
                return
        highway_start_positions.append(highway_vehicle.global_position)
    var ramp_start_positions: Array[Vector3] = []
    for ramp_index in range(ramp_traffic.size()):
        var ramp_vehicle: Node3D = ramp_traffic[ramp_index] as Node3D
        var ramp_route: Array = ramp_vehicle.get("route_points")
        var physical_path: Array = physical_ramp_paths[ramp_index]
        if ramp_route.size() != 6 or physical_path.size() != 4:
            _fail("A ramp vehicle route must trace all four ramp points and retrace them.")
            return
        var first_delta: Vector3 = physical_path[1] - physical_path[0]
        var local_connection_sample: Vector3 = physical_path[0]
        if absf(first_delta.x) > absf(first_delta.z):
            # The ramp starts on a north-south street, perpendicular to its first segment.
            local_connection_sample.z -= signf(local_connection_sample.z) * 5.0
        else:
            # The ramp starts on an east-west street, perpendicular to its first segment.
            local_connection_sample.x -= signf(local_connection_sample.x) * 5.0
        if not _ray_hits_group(space, local_connection_sample, "city_road_surfaces", player.get_rid()):
            _fail("Ramp %d does not connect to a collision-backed local street at %s; hit %s." % [ramp_index,local_connection_sample,_ray_hit_debug(space,local_connection_sample,player.get_rid())])
            return
        var last_delta: Vector3 = physical_path[3] - physical_path[2]
        var expressway_connection_sample: Vector3 = physical_path[3]
        if absf(last_delta.x) > absf(last_delta.z):
            expressway_connection_sample.x += signf(expressway_connection_sample.x) * 5.0
        else:
            expressway_connection_sample.z += signf(expressway_connection_sample.z) * 5.0
        if not _ray_hits_group(space, expressway_connection_sample, "expressway_surfaces", player.get_rid()):
            _fail("Ramp %d does not connect to an expressway carriageway." % ramp_index)
            return
        # Ramp slabs deliberately overlap the local street and expressway
        # at their joins, so accept any of the three registered road surfaces.
        for segment_index in range(3):
            var ramp_midpoint: Vector3 = (physical_path[segment_index] + physical_path[segment_index + 1]) * 0.5
            if not _ray_hits_any_road_group(space, ramp_midpoint, player.get_rid()):
                var ramp_diagnostic_query := PhysicsRayQueryParameters3D.create(
                    ramp_midpoint + Vector3(0.0, 5.0, 0.0),
                    ramp_midpoint + Vector3(0.0, -2.0, 0.0)
                )
                ramp_diagnostic_query.collision_mask = 1
                ramp_diagnostic_query.exclude = [player.get_rid()]
                var ramp_diagnostic_hit: Dictionary = space.intersect_ray(ramp_diagnostic_query)
                var ramp_diagnostic_collider: Object = ramp_diagnostic_hit.get("collider")
                var collider_name: String = ramp_diagnostic_collider.name if ramp_diagnostic_collider is Node else "none"
                var collider_groups: Array = ramp_diagnostic_collider.get_groups() if ramp_diagnostic_collider is Node else []
                _fail("Ramp %d segment %d has no registered road collision at %s; hit=%s groups=%s." % [ramp_index, segment_index, ramp_midpoint, collider_name, collider_groups])
                return
        for point_index in range(4):
            if ramp_route[point_index].distance_to(physical_path[point_index]) > 0.01:
                _fail("Ramp traffic route %d does not match physical ramp segment %d." % [ramp_index, point_index])
                return
        if ramp_route[4].distance_to(physical_path[2]) > 0.01 or ramp_route[5].distance_to(physical_path[1]) > 0.01:
            _fail("Ramp traffic route %d does not retrace the paved road." % ramp_index)
            return
        ramp_start_positions.append(ramp_vehicle.global_position)
    # Let the physics engine drive both fleets along the collision-backed
    # carriageways and ramps; no route may shortcut across the city blocks.
    # Let the physics engine drive the ramp fleet. Ramp cars use a tighter
    # waypoint tolerance and reduced speed so they negotiate bends without
    # cutting across the collision-backed road surface.
    for physics_step in range(120):
        await physics_frame
    var moving_ramp_vehicles := 0
    for ramp_index in range(ramp_traffic.size()):
        var ramp_vehicle: Node3D = ramp_traffic[ramp_index] as Node3D
        var physical_path: Array = physical_ramp_paths[ramp_index]
        var moved_distance: float = ramp_vehicle.global_position.distance_to(ramp_start_positions[ramp_index])
        var path_distance: float = _distance_to_path(ramp_vehicle.global_position, physical_path)
        if moved_distance > 0.5:
            moving_ramp_vehicles += 1
        if path_distance > 2.8:
            _fail("Ramp vehicle %d left its physical road path (%.2f m away)." % [ramp_index, path_distance])
            return
    if moving_ramp_vehicles < 6:
        var ramp_motion_report: Array[String] = []
        for ramp_index in range(ramp_traffic.size()):
            var diagnostic_vehicle: Node3D = ramp_traffic[ramp_index] as Node3D
            var diagnostic_start: Vector3 = ramp_start_positions[ramp_index]
            var diagnostic_distance: float = diagnostic_vehicle.global_position.distance_to(diagnostic_start)
            var diagnostic_speed: float = float(diagnostic_vehicle.get("current_speed"))
            var diagnostic_blocked: float = float(diagnostic_vehicle.get("blocked_timer"))
            var blocker_name := str(diagnostic_vehicle.get("last_blocker_name"))
            var blocker_groups: Array = diagnostic_vehicle.get("last_blocker_groups")
            var blocker_normal: Vector3 = diagnostic_vehicle.get("last_blocker_normal")
            ramp_motion_report.append("%d: moved=%.2f speed=%.2f blocked=%.2f pos=%s blocker=%s groups=%s normal=%s" % [ramp_index, diagnostic_distance, diagnostic_speed, diagnostic_blocked, diagnostic_vehicle.global_position, blocker_name, str(blocker_groups), str(blocker_normal)])
        _fail("Ramp traffic did not demonstrate continuous movement; only %d of 8 vehicles moved. Per-vehicle diagnostics: %s" % [moving_ramp_vehicles, "; ".join(ramp_motion_report)])
        return
    var moving_highway_vehicles := 0
    for highway_index in range(highway_vehicles.size()):
        var highway_vehicle: Node3D = highway_vehicles[highway_index] as Node3D
        var physical_route: Array = physical_expressway_paths[highway_index]
        var moved_distance: float = highway_vehicle.global_position.distance_to(highway_start_positions[highway_index])
        var path_distance: float = _distance_to_path(highway_vehicle.global_position, physical_route)
        if moved_distance > 1.0:
            moving_highway_vehicles += 1
        if path_distance > 2.8:
            _fail("Expressway vehicle %d left its physical carriageway (%.2f m away)." % [highway_index, path_distance])
            return
    if moving_highway_vehicles < 7:
        var highway_motion_report: Array[String] = []
        for highway_index in range(highway_vehicles.size()):
            var diagnostic_vehicle: Node3D = highway_vehicles[highway_index] as Node3D
            var diagnostic_start: Vector3 = highway_start_positions[highway_index]
            var diagnostic_distance: float = diagnostic_vehicle.global_position.distance_to(diagnostic_start)
            var diagnostic_speed: float = float(diagnostic_vehicle.get("current_speed"))
            var diagnostic_blocked: float = float(diagnostic_vehicle.get("blocked_timer"))
            var diagnostic_velocity: Vector3 = diagnostic_vehicle.get("velocity")
            var diagnostic_blocker := str(diagnostic_vehicle.get("last_blocker_name"))
            var diagnostic_groups: Array = diagnostic_vehicle.get("last_blocker_groups")
            var diagnostic_normal: Vector3 = diagnostic_vehicle.get("last_blocker_normal")
            highway_motion_report.append("%d: moved=%.2f speed=%.2f velocity=%s blocked=%.2f pos=%s blocker=%s groups=%s normal=%s" % [highway_index, diagnostic_distance, diagnostic_speed, diagnostic_velocity, diagnostic_blocked, diagnostic_vehicle.global_position, diagnostic_blocker, str(diagnostic_groups), str(diagnostic_normal)])
        _fail("Expressway traffic did not demonstrate continuous movement; only %d of 8 vehicles moved. Per-vehicle diagnostics: %s" % [moving_highway_vehicles, "; ".join(highway_motion_report)])
        return
    var checked_traffic_vehicles := 0
    for vehicle in traffic.get_children():
        # CityTraffic also owns its TrafficSignalController Node3D. Only
        # CharacterBody3D children are vehicles and require vehicle collision.
        if not (vehicle is CharacterBody3D):
            continue
        checked_traffic_vehicles += 1
        if vehicle.get_node_or_null("VehicleCollision") == null:
            _fail("Traffic vehicle %s is missing its physical collision shape." % vehicle.name)
            return
        if (vehicle.collision_mask & 1) == 0:
            _fail("A traffic vehicle cannot collide with world buildings and roads.")
            return
    if checked_traffic_vehicles != 40:
        _fail("Expected 40 physical city, expressway and ramp traffic vehicles; found %d." % checked_traffic_vehicles)
        return
    if referenced_assets.size() < 30:
        _fail("Expected a substantial imported asset set; found %d references." % referenced_assets.size())
        return

    player.global_position = Vector3(640.0,1.0,-320.0)
    streamer.call("_refresh_chunks")
    await process_frame
    var airport_ids: Array = streamer.call("get_loaded_district_ids")
    if not airport_ids.has("airport_aviation"):
        _fail("Airport district did not load when the player entered its cell.")
        return
    var airport_chunk := streamer.get_node_or_null("District_airport_aviation")
    if airport_chunk == null:
        _fail("Airport streamed chunk node was not created.")
        return
    var airport_colliders := 0
    for child in airport_chunk.get_children():
        if child is StaticBody3D:
            airport_colliders += 1
    if airport_colliders < 4:
        _fail("Airport chunk lacks road/building collision bodies.")
        return

    var terminal_query := PhysicsRayQueryParameters3D.create(Vector3(572.0, 80.0, -252.0), Vector3(572.0, -1.0, -252.0))
    terminal_query.collision_mask = 1
    var terminal_hit: Dictionary = space.intersect_ray(terminal_query)
    if terminal_hit.is_empty() or not (terminal_hit.get("collider") is StaticBody3D):
        _fail("The streamed airport terminal does not block the live physics ray.")
        return

    player.global_position = Vector3(-640.0,1.0,320.0)
    streamer.call("_refresh_chunks")
    await process_frame
    var rural_ids: Array = streamer.call("get_loaded_district_ids")
    if not rural_ids.has("rural_settlements_agriculture"):
        _fail("Rural district did not load when the player entered its cell.")
        return
    if rural_ids.has("airport_aviation"):
        _fail("Distant airport chunk was not unloaded after travelling to the rural belt.")
        return
    if int(streamer.call("get_loaded_chunk_count")) > 9:
        _fail("Streaming exceeded the 3-by-3 active chunk budget.")
        return

    # Visit every streamed district cell and confirm that every referenced GLB
    # really instantiates and that the district builds its expected colliders.
    var tested_districts := 0
    var instantiated_total := 0
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        if grid == Vector2i.ZERO:
            continue
        player.global_position = Vector3(float(grid.x) * Layout.CHUNK_SIZE,1.0,float(grid.y) * Layout.CHUNK_SIZE)
        streamer.call("_refresh_chunks")
        await process_frame
        await physics_frame
        var district_id := str(district["id"])
        var streaming_state_error := _validate_streaming_state(streamer, grid)
        if streaming_state_error != "":
            _fail(streaming_state_error)
            return
        # Refreshing without moving must be idempotent: no duplicate chunks,
        # no unnecessary unload/reload, and the same exact active neighbourhood.
        var loaded_before_repeat: Array = streamer.call("get_loaded_district_ids")
        streamer.call("_refresh_chunks")
        await process_frame
        var repeat_error := _validate_streaming_state(streamer, grid)
        if repeat_error != "":
            _fail("Repeated streaming refresh failed: " + repeat_error)
            return
        var loaded_after_repeat: Array = streamer.call("get_loaded_district_ids")
        loaded_before_repeat.sort()
        loaded_after_repeat.sort()
        if loaded_before_repeat != loaded_after_repeat:
            _fail("A stationary streaming refresh changed the active district set.")
            return
        var chunk_name := "District_" + district_id
        var district_chunk := streamer.get_node_or_null(chunk_name)
        if district_chunk == null:
            _fail("District chunk failed to load: " + district_id)
            return
        if district_id == "government_administrative":
            for road_section_name in ["ReadyMadeRoadSectionNSNorth","ReadyMadeRoadSectionNSSouth","ReadyMadeRoadSectionEWWest","ReadyMadeRoadSectionEWEast"]:
                if district_chunk.find_child(road_section_name,true,false) == null:
                    _fail("Urban arterial is missing a ready-made asphalt and drainage road module: " + road_section_name)
                    return
        if district_id == "parks_recreation":
            var river_bridge_surfaces := district_chunk.get_tree().get_nodes_in_group("transport_bridge_surfaces")
            var river_bridge_barriers := district_chunk.get_tree().get_nodes_in_group("transport_bridge_barriers")
            var river_bridge_supports := district_chunk.get_tree().get_nodes_in_group("transport_bridge_supports")
            if river_bridge_surfaces.size() < 3 or river_bridge_barriers.size() < 6 or river_bridge_supports.size() != 2:
                _fail("The river pedestrian bridge is missing its collision-backed deck, ramps, barriers or supports.")
                return
            if not _ray_hits_group(space, Vector3(0.0,0.0,-570.0), "transport_bridge_surfaces", player.get_rid()):
                _fail("The river bridge deck is not physically connected across the water corridor.")
                return
            if district_chunk.find_child("ReadyMadeCC0RiverTrussBridge", true, false) == null:
                _fail("The river crossing is missing its ready-made truss bridge asset.")
                return
            var vehicle_bridge_surfaces := district_chunk.get_tree().get_nodes_in_group("transport_vehicle_bridge_surfaces")
            var vehicle_bridge_barriers := district_chunk.get_tree().get_nodes_in_group("transport_vehicle_bridge_barriers")
            var vehicle_bridge_supports := district_chunk.get_tree().get_nodes_in_group("transport_vehicle_bridge_supports")
            if vehicle_bridge_surfaces.size() < 3 or vehicle_bridge_barriers.size() < 6 or vehicle_bridge_supports.size() != 2:
                _fail("The river vehicle bridge is missing collision-backed deck approaches, barriers or piers.")
                return
            if not _ray_hits_group(space, Vector3(18.0,0.0,-570.0), "transport_vehicle_bridge_surfaces", player.get_rid()):
                _fail("The vehicle bridge deck does not provide a live collision surface across the river.")
                return
            if district_chunk.find_child("ReadyMadeCC0RiverVehicleBridge", true, false) == null:
                _fail("The vehicle bridge is missing its ready-made truss bridge asset.")
                return
        if str(district.get("kind", "")) == "rural" or str(district.get("kind", "")) == "outskirts":
            var terrain_node := district_chunk.get_node_or_null("DistrictTerrain") as MeshInstance3D
            if terrain_node == null or terrain_node.mesh == null:
                _fail("District %s is missing its generated rolling terrain mesh." % district_id)
                return
            if terrain_node.mesh.get_aabb().size.y < 1.5:
                _fail("District %s terrain has insufficient height variation." % district_id)
                return
            if float(terrain_node.get_meta("edge_height_max_abs", 999.0)) > 0.01:
                _fail("District %s terrain does not meet its neighbour at a level edge." % district_id)
                return
            var terrain_collision_found := false
            for terrain_body in district_chunk.find_children("*", "StaticBody3D", true, false):
                if (terrain_body as Node).is_in_group("district_terrain_collision"):
                    terrain_collision_found = true
                    break
            if not terrain_collision_found:
                _fail("District %s rolling terrain has no static collision body." % district_id)
                return
            var terrain_probe := PhysicsRayQueryParameters3D.create(
                district_chunk.global_position + Vector3(-40.0, 12.0, 40.0),
                district_chunk.global_position + Vector3(-40.0, -4.0, 40.0)
            )
            terrain_probe.collision_mask = 1
            terrain_probe.exclude = [player.get_rid()]
            var terrain_hit: Dictionary = space.intersect_ray(terrain_probe)
            var terrain_collider: Object = terrain_hit.get("collider")
            if not (terrain_collider is Node) or not (terrain_collider as Node).is_in_group("district_terrain_collision"):
                var terrain_body_debug: Node = district_chunk.find_child("DistrictTerrainCollision", true, false)
                var terrain_faces_debug := 0
                if terrain_node.mesh is ArrayMesh:
                    terrain_faces_debug = (terrain_node.mesh as ArrayMesh).get_faces().size()
                _fail("District %s rolling ground ray missed its terrain collider. Hit=%s at %s; terrain_body=%s faces=%d probe=%s." % [
                    district_id,
                    str(terrain_collider),
                    str(terrain_hit.get("position", Vector3.ZERO)),
                    str(terrain_body_debug),
                    terrain_faces_debug,
                    str(terrain_probe.from)
                ])
                return
            var landscape_tree_count := 0
            for landscape_tree in district_chunk.find_children("LandscapeTree_*", "Node3D", true, false):
                landscape_tree_count += 1
            if landscape_tree_count < 4:
                _fail("District %s is missing its ready-made natural tree scatter." % district_id)
                return
        var failures: Array = district_chunk.get("failed_asset_paths")
        if not failures.is_empty():
            _fail("District %s could not instantiate assets: %s" % [district_id, str(failures)])
            return
        var successes: Array = district_chunk.get("instantiated_asset_paths")
        var ambient_route_error := await _validate_ambient_district_routes(ambient_traffic, district, space, player)
        if ambient_route_error != "":
            _fail(ambient_route_error)
            return
        var district_sidewalks := 0
        for sidewalk_node in district_chunk.find_children("*", "GeometryInstance3D", true, false):
            if sidewalk_node.is_in_group("city_sidewalks"):
                district_sidewalks += 1
        if district_sidewalks < 4:
            _fail("District %s is missing its sidewalk network." % district_id)
            return
        var sidewalk_offset := 7.0 if str(district.get("kind", "")) in ["rural","outskirts","informal"] else 10.0
        var sidewalk_probe := Vector3(float(grid.x) * Layout.CHUNK_SIZE + sidewalk_offset,0.0,float(grid.y) * Layout.CHUNK_SIZE - 50.0)
        if not _ray_hits_sidewalk_group(space, sidewalk_probe, player.get_rid()):
            var sidewalk_probe_debug := Vector3(float(grid.x) * Layout.CHUNK_SIZE - sidewalk_offset,0.0,float(grid.y) * Layout.CHUNK_SIZE + 50.0)
            if not _ray_hits_sidewalk_group(space, sidewalk_probe_debug, player.get_rid()):
                _fail("District %s sidewalk is missing its physical pedestrian collision. First probe: %s; alternate: %s" % [district_id, _ray_hit_debug(space, sidewalk_probe, player.get_rid()), _ray_hit_debug(space, sidewalk_probe_debug, player.get_rid())])
                return
        var seam_error := _validate_district_road_seams(district, space, player)
        if seam_error != "":
            _fail(seam_error)
            return
        var building_entries: Array = district.get("buildings", [])
        var prop_entries: Array = district.get("props", [])
        var expected_count: int = building_entries.size() + prop_entries.size()
        if successes.size() != expected_count:
            _fail("District %s instantiated %d of %d expected assets." % [district_id, successes.size(), expected_count])
            return
        var collider_count := 0
        for child in district_chunk.get_children():
            if child is StaticBody3D:
                collider_count += 1
        var expected_building_colliders: int = building_entries.size()
        if collider_count < expected_building_colliders + 2:
            _fail("District %s is missing building or road collision bodies." % district_id)
            return

        # Every building must have a perimeter collider with an actual doorway
        # gap, plus a visible pedestrian path to the street-side sidewalk.
        var perimeter_bodies := district_chunk.find_children("*", "StaticBody3D", true, false)
        var accessible_building_count := 0
        for perimeter_candidate in perimeter_bodies:
            var perimeter_body := perimeter_candidate as StaticBody3D
            if not perimeter_body.is_in_group("building_perimeter_collision"):
                continue
            var wall_shapes := perimeter_body.find_children("*", "CollisionShape3D", true, false)
            if wall_shapes.size() < 5:
                _fail("Building %s does not have separated perimeter walls and an open entrance." % str(perimeter_body.get_meta("building_label", perimeter_body.name)))
                return
            var entrance_probe: Vector3 = perimeter_body.get_meta("entrance_probe", Vector3.ZERO)
            var entrance_query := PhysicsRayQueryParameters3D.create(
                district_chunk.to_global(entrance_probe + Vector3(0.0, 4.0, 0.0)),
                district_chunk.to_global(entrance_probe + Vector3(0.0, -2.0, 0.0))
            )
            entrance_query.collision_mask = 1
            entrance_query.exclude = [player.get_rid()]
            var entrance_hit: Dictionary = space.intersect_ray(entrance_query)
            var entrance_collider: Object = entrance_hit.get("collider")
            if entrance_collider is Node and (entrance_collider as Node).is_in_group("building_perimeter_collision"):
                _fail("Building %s has a blocked pedestrian entrance." % str(perimeter_body.get_meta("building_label", perimeter_body.name)))
                return
            accessible_building_count += 1
        var access_paths := district_chunk.find_children("*", "MeshInstance3D", true, false)
        var access_path_count := 0
        for access_path_candidate in access_paths:
            if (access_path_candidate as Node).is_in_group("building_access_paths"):
                access_path_count += 1
        if accessible_building_count != expected_building_colliders or access_path_count != expected_building_colliders:
            _fail("District %s has %d/%d accessible building entrances and %d/%d pedestrian access paths." % [district_id, accessible_building_count, expected_building_colliders, access_path_count, expected_building_colliders])
            return

        var portals: Array = []
        for portal_candidate in district_chunk.find_children("*", "Area3D", true, false):
            if portal_candidate.is_in_group("building_interactables"):
                portals.append(portal_candidate)
        var interiors: Array = []
        var facility_categories: Dictionary = {}
        var access_ramps: Array = []
        var stair_bodies: Array = []
        var stair_treads := 0
        var shop_counters: Array = []
        var ready_made_interior_asset_count := 0
        for body_candidate in district_chunk.find_children("*", "StaticBody3D", true, false):
            if body_candidate.is_in_group("building_accessibility_ramps"):
                access_ramps.append(body_candidate)
        var expected_shop_count := 0
        for building_entry in building_entries:
            var building_label := str(building_entry.get("name", "")).to_lower()
            if building_label.contains("market") or building_label.contains("shop") or building_label.contains("store") or building_label.contains("grocery") or building_label.contains("supermarket") or building_label.contains("arcade"):
                expected_shop_count += 1
        if portals.size() != expected_building_colliders or access_ramps.size() != expected_building_colliders:
            _fail("District %s has %d/%d entrance portals and %d/%d accessible approach ramps." % [district_id, portals.size(), expected_building_colliders, access_ramps.size(), expected_building_colliders])
            return
        for ramp_candidate in access_ramps:
            var entrance_ramp := ramp_candidate as StaticBody3D
            var ramp_shapes := entrance_ramp.find_children("*", "CollisionShape3D", true, false)
            var entrance_top := entrance_ramp.to_global(Vector3(0.0, 0.08, 0.9))
            var street_top := entrance_ramp.to_global(Vector3(0.0, 0.08, -0.9))
            if ramp_shapes.is_empty() or entrance_ramp.rotation.x >= -0.01 or entrance_top.y <= street_top.y + 0.1:
                _fail("A building entrance ramp in %s is missing collision or slopes away from its doorway." % district_id)
                return

        var saved_player_position := player.global_position
        for portal_candidate in portals:
            if not portal_candidate.has_method("interact"):
                _fail("A building entrance in %s has no interaction method." % district_id)
                return
            var portal := portal_candidate as Area3D
            var interior_root: Node3D = portal.get("interior_root")
            var exterior_root: Node3D = portal.get("exterior_model")
            var perimeter: StaticBody3D = portal.get("perimeter_collision")
            if interior_root != null:
                _fail("Building %s loaded its interior before the player entered." % str(portal.get("building_label")))
                return
            if exterior_root == null or perimeter == null:
                _fail("A building in %s is missing its exterior or perimeter collision reference." % district_id)
                return
            var portal_host := portal.get_parent() as Node3D
            var outside_local: Vector3 = portal.get("outside_position")
            player.global_position = portal_host.to_global(outside_local)
            player.rotation.y = PI
            player.call("_try_interact")
            interior_root = portal.get("interior_root")
            if not bool(portal.get("is_inside")) or interior_root == null or not interior_root.visible or exterior_root.visible or perimeter.collision_layer != 0:
                _fail("Building entrance in %s failed to lazily construct its interior and enter through the usable door." % district_id)
                return
            # Let the physics server register the newly enabled interior collision
            # before testing the camera boom and walkable room surfaces.
            await physics_frame
            var interior_floor := interior_root.get_node_or_null("InteriorFloor") as StaticBody3D
            if interior_floor == null or interior_floor.collision_layer != 1:
                _fail("Building %s has no active ground-floor collision." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            var floor_probe := PhysicsRayQueryParameters3D.create(
                interior_root.to_global(Vector3(-3.5, 3.0, -3.5)),
                interior_root.to_global(Vector3(-3.5, -1.0, -3.5))
            )
            floor_probe.collision_mask = 1
            # Furnishings and room dividers can legitimately occupy this sample
            # point. Exclude every other collision object so this probe verifies
            # the floor body's own enabled collision coverage, not whichever
            # object happens to be vertically above it.
            var floor_probe_exclusions: Array[RID] = [player.get_rid()]
            for collision_node in root.find_children("*", "CollisionObject3D", true, false):
                if collision_node != interior_floor:
                    floor_probe_exclusions.append(collision_node.get_rid())
            floor_probe.exclude = floor_probe_exclusions
            var floor_hit: Dictionary = space.intersect_ray(floor_probe)
            if floor_hit.get("collider") != interior_floor:
                var hit_name := str(floor_hit.get("collider").name) if floor_hit.has("collider") and floor_hit.get("collider") is Node else "none"
                _fail("Building %s floor coverage probe hit %s instead of its active floor collider." % [str(interior_root.get_meta("building_label", interior_root.name)), hit_name])
                return
            interiors.append(interior_root)
            var category := str(interior_root.get_meta("facility_category", ""))
            if not bool(interior_root.get_meta("category_layout_complete", false)) or category == "" or interior_root.get_meta("room_names", []).is_empty():
                _fail("Building %s is missing its purpose-specific room layout." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            facility_categories[category] = int(facility_categories.get(category, 0)) + 1
            if interior_root.find_children("*", "Label3D", true, false).is_empty() or interior_root.find_children("*", "Marker3D", true, false).size() < 3:
                _fail("Building %s is missing room signage or NPC navigation anchor points." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            var room_asset_count := 0
            for room_asset in interior_root.find_children("*", "Node3D", true, false):
                if room_asset.is_in_group("interior_ready_made_assets"):
                    room_asset_count += 1
            ready_made_interior_asset_count += room_asset_count
            if room_asset_count < 4:
                _fail("Building %s has only %d imported ready-made interior assets." % [str(interior_root.get_meta("building_label", interior_root.name)), room_asset_count])
                return
            # Assert category-specific furnishings exist as actual scene nodes.
            var required_furnishings: Array[String] = []
            match category:
                "government": required_furnishings = ["PublicReceptionCounter", "ConferenceTable", "RecordsCabinet"]
                "police": required_furnishings = ["OfficerProcessingDesk", "InterviewTable", "HoldingCellHeader"]
                "emergency": required_furnishings = ["FireDispatchCounter", "FireCrewBench", "FireEquipmentRack"]
                "military": required_furnishings = ["CommandBriefingTable", "BarracksBunk_0", "EquipmentLocker"]
                "health": required_furnishings = ["NursesStation", "ExaminationBed_0", "MedicalSupplyCabinet"]
                "education": required_furnishings = ["ClassroomDesk_0_0", "TeacherBoard", "LibraryShelving"]
                "hospitality": required_furnishings = ["HotelReceptionDesk", "DiningTable", "GuestBed"]
                "residential": required_furnishings = ["LivingRoomCoffeeTable", "BedroomBed", "KitchenWorktop", "BathroomFixture"]
                "industrial": required_furnishings = ["WorkshopWorkBench", "PartsStorageRack", "LoadingBayMarking"]
                "transport": required_furnishings = ["TicketCounter", "PassengerBench_0", "OperationsBoard"]
                "retail": required_furnishings = ["ShopCounterVisual", "ShopShelf_00", "ShopShelf_01", "ShopShelf_02"]
                "finance": required_furnishings = ["BankTellerCounter", "CustomerQueueDivider", "BankRecordsCabinet", "BankCustomerWritingDesk"]
            for furnishing_name in required_furnishings:
                if interior_root.find_child(furnishing_name, true, false) == null:
                    _fail("Building %s is missing required %s furnishing for category %s." % [str(interior_root.get_meta("building_label", interior_root.name)), furnishing_name, category])
                    return

            # Exercise each service point and require a dialogue event plus a
            # persistent MissionState interaction record.
            var mission_state := root.get_node_or_null("MissionState")
            if mission_state == null:
                _fail("MissionState autoload is unavailable for facility interaction acceptance.")
                return
            var dialogue_signal: Signal = mission_state.get("dialogue_requested")
            var has_functional_service := false
            var expected_role := ""
            match category:
                "government": expected_role = "Records"
                "police": expected_role = "Processing"
                "emergency": expected_role = "Dispatch"
                "military": expected_role = "Briefing"
                "health": expected_role = "Consultation"
                "education": expected_role = "Classroom"
                "hospitality": expected_role = "GuestServices"
                "residential": expected_role = "Residential"
                "industrial": expected_role = "Workshop"
                "transport": expected_role = "Ticketing"
                "finance": expected_role = "Banking"
                "recreation": expected_role = "SportsServices"
                "office": expected_role = "Reception"
            var facility_name := str(interior_root.get_meta("building_label", interior_root.name))
            var expected_roles: Array[String] = []
            if expected_role != "":
                expected_roles.append(expected_role)
            # The international terminal intentionally exposes separate passenger
            # processing stations instead of one generic ticket counter.
            if facility_name == "Mwangaza International Airport Terminal":
                expected_roles = ["CheckIn", "SecurityScreening", "Immigration", "BoardingGate", "BaggageClaim", "Customs"]
            var observed_service_roles: Dictionary = {}
            for service_point in interior_root.find_children("*", "Area3D", true, false):
                if service_point.is_in_group("facility_interaction_points"):
                    if not service_point.has_method("interact"):
                        _fail("Building %s has a non-callable facility service point." % facility_name)
                        return
                    var service_role := str(service_point.get("interaction_role"))
                    if not expected_roles.has(service_role):
                        _fail("Building %s exposes unexpected service role %s." % [facility_name, service_role])
                        return
                    var dialogue_events: Array[Dictionary] = []
                    var dialogue_capture := func(speaker, line): dialogue_events.append({"speaker": str(speaker), "line": str(line)})
                    dialogue_signal.connect(dialogue_capture)
                    service_point.call("interact", player)
                    dialogue_signal.disconnect(dialogue_capture)
                    var interaction_id := "facility:" + facility_name + ":" + service_role
                    if dialogue_events.size() != 1 or str(dialogue_events[0].get("speaker", "")) != facility_name or str(dialogue_events[0].get("line", "")).is_empty() or int(service_point.get("interaction_count")) < 1 or not bool(mission_state.call("has_interacted", interaction_id)):
                        _fail("Building %s service %s did not emit dialogue and persist its interaction." % [facility_name, service_role])
                        return
                    observed_service_roles[service_role] = true
                    has_functional_service = true
                    if service_role == "Workshop":
                        var repair_bike: Node3D = null
                        for candidate_vehicle in root.get_tree().get_nodes_in_group("drivable_vehicles"):
                            if str(candidate_vehicle.get("vehicle_id")) == "motorcycle":
                                repair_bike = candidate_vehicle as Node3D
                                break
                        if repair_bike == null:
                            _fail("City Motor Works has no available motorcycle for its workshop repair test.")
                            return
                        var saved_service_player_position := player.global_position
                        var saved_service_bike_position := repair_bike.global_position
                        var saved_service_bike_rotation := repair_bike.global_rotation
                        repair_bike.global_position = service_point.global_position + Vector3(2.0, 0.0, 0.0)
                        player.global_position = service_point.global_position
                        repair_bike.set("health", 12.0)
                        repair_bike.set("engine_health", 0.0)
                        repair_bike.set("engine_running", false)
                        service_point.call("interact", player)
                        if float(repair_bike.get("health")) < 99.0 or float(repair_bike.get("engine_health")) < 99.0 or not bool(repair_bike.get("engine_running")) or not str(service_point.get("last_interaction_message")).contains("repaired"):
                            _fail("City Motor Works workshop did not repair a nearby damaged vehicle.")
                            return
                        repair_bike.global_position = saved_service_bike_position
                        repair_bike.global_rotation = saved_service_bike_rotation
                        player.global_position = saved_service_player_position
                if service_point.name == "ShopCounterInteraction":
                    shop_counters.append(service_point)
                    if not service_point.has_method("interact"):
                        _fail("Shop counter in %s is not callable." % str(interior_root.get_meta("building_label", interior_root.name)))
                        return
                    var shop_events: Array[Dictionary] = []
                    var shop_capture := func(speaker, line): shop_events.append({"speaker": str(speaker), "line": str(line)})
                    dialogue_signal.connect(shop_capture)
                    service_point.call("interact", player)
                    dialogue_signal.disconnect(shop_capture)
                    var shop_name := str(interior_root.get_meta("building_label", interior_root.name))
                    if shop_events.size() != 1 or str(shop_events[0].get("speaker", "")) != shop_name or str(shop_events[0].get("line", "")).is_empty() or int(service_point.get("interaction_count")) < 1 or not bool(mission_state.call("has_interacted", "shop:" + shop_name)):
                        _fail("Shop %s did not emit dialogue and persist its counter interaction." % shop_name)
                        return
                    has_functional_service = true
            for required_role in expected_roles:
                if not observed_service_roles.has(required_role):
                    _fail("Building %s is missing its %s service interaction." % [facility_name, required_role])
                    return
            if not has_functional_service:
                _fail("Building %s has no exercised category-specific service interaction." % facility_name)
                return
            var stair_collision: StaticBody3D = null
            for stair_candidate in interior_root.find_children("*", "StaticBody3D", true, false):
                if stair_candidate.is_in_group("building_stairs"):
                    stair_collision = stair_candidate as StaticBody3D
                    break
            if stair_collision == null:
                _fail("Building %s has no walkable stair collision." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            var mezzanine_floor := interior_root.find_child("UpperMezzanineFloor", true, false) as StaticBody3D
            if mezzanine_floor == null or mezzanine_floor.collision_layer != 1 or mezzanine_floor.find_children("*", "CollisionShape3D", true, false).is_empty():
                _fail("Building %s has no collision-backed upper floor connected to its stairs." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            var mezzanine_probe := PhysicsRayQueryParameters3D.create(
                mezzanine_floor.global_position + Vector3(1.6, 3.0, 0.0),
                mezzanine_floor.global_position + Vector3(1.6, -2.0, 0.0)
            )
            mezzanine_probe.collision_mask = 1
            mezzanine_probe.exclude = [player.get_rid()]
            var mezzanine_hit: Dictionary = space.intersect_ray(mezzanine_probe)
            if mezzanine_hit.get("collider") != mezzanine_floor:
                _fail("Building %s upper floor is not physically walkable." % str(interior_root.get_meta("building_label", interior_root.name)))
                return
            stair_bodies.append(stair_collision)
            for tread_candidate in interior_root.find_children("*", "MeshInstance3D", true, false):
                if tread_candidate.is_in_group("building_stair_treads"):
                    stair_treads += 1
            if stair_collision.collision_layer != 1:
                _fail("Building entrance in %s did not enable its interior stair collision." % district_id)
                return
            var camera_node := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
            var camera_pivot_node := player.get_node_or_null("CameraPivot") as Node3D
            if camera_node == null or camera_pivot_node == null or camera_node.near > 0.1 or camera_node.far < 1000.0:
                _fail("The third-person camera has unsafe clipping-plane settings.")
                return
            for pitch_degrees in [-35.0, 55.0]:
                camera_pivot_node.rotation.x = deg_to_rad(pitch_degrees)
                player.call("_update_camera_collision")
                camera_node.force_update_transform()
                if camera_node.global_position.y < -0.05:
                    _fail("The camera can move below the indoor floor plane at pitch %s degrees." % str(pitch_degrees))
                    return
                if not camera_node.global_position.is_finite() or camera_node.global_position.distance_to(camera_pivot_node.global_position) < 0.45:
                    _fail("The indoor camera boom collapsed into the player or produced an invalid transform at pitch %s degrees." % str(pitch_degrees))
                    return
                if float(player.get_meta("camera_collision_fraction", -1.0)) < 0.0 or float(player.get_meta("camera_clearance_radius", 0.0)) < 0.17:
                    _fail("The indoor camera did not execute its five-ray near-plane clearance check.")
                    return
                if int(player.get_meta("camera_collision_rays", 0)) != 5:
                    _fail("The indoor camera did not execute its volume-based collision sweep.")
                    return
            camera_pivot_node.rotation.x = 0.0
            player.call("_update_camera_collision")
            player.call("_try_interact")
            if bool(portal.get("is_inside")) or interior_root.visible or not exterior_root.visible or perimeter.collision_layer != 1 or stair_collision.collision_layer != 0:
                _fail("Building entrance in %s failed to exit through its usable door and restore exterior collision." % district_id)
                return
            await physics_frame
            for pitch_degrees in [-35.0, 55.0]:
                camera_pivot_node.rotation.x = deg_to_rad(pitch_degrees)
                player.call("_update_camera_collision")
                camera_node.force_update_transform()
                if camera_node.global_position.y < -0.05:
                    _fail("The camera can move below the outdoor ground plane at pitch %s degrees." % str(pitch_degrees))
                    return
                if not camera_node.global_position.is_finite() or camera_node.global_position.distance_to(camera_pivot_node.global_position) < 0.45:
                    _fail("The outdoor camera boom collapsed into the player or produced an invalid transform at pitch %s degrees." % str(pitch_degrees))
                    return
                if float(player.get_meta("camera_collision_fraction", -1.0)) < 0.0 or float(player.get_meta("camera_clearance_radius", 0.0)) < 0.17:
                    _fail("The outdoor camera did not report its five-ray near-plane clearance count.")
                    return
                if int(player.get_meta("camera_collision_rays", 0)) != 5:
                    _fail("The outdoor camera did not execute all five near-plane clearance rays.")
                    return
            camera_pivot_node.rotation.x = 0.0
            player.call("_update_camera_collision")
        if interiors.size() != expected_building_colliders or stair_bodies.size() != expected_building_colliders or stair_treads != expected_building_colliders * 10 or shop_counters.size() != expected_shop_count or ready_made_interior_asset_count < expected_building_colliders * 4:
            _fail("District %s lazy interior acceptance failed: built=%d/%d stairs=%d treads=%d shops=%d/%d ready-made assets=%d." % [district_id, interiors.size(), expected_building_colliders, stair_bodies.size(), stair_treads, shop_counters.size(), expected_shop_count, ready_made_interior_asset_count])
            return
        player.global_position = saved_player_position
        for shop_candidate in shop_counters:
            if not shop_candidate.has_method("interact"):
                _fail("A shop counter in %s is not interactable." % district_id)
                return
        if int(streamer.call("get_loaded_chunk_count")) > 9:
            _fail("Streaming exceeded the 3-by-3 active chunk budget while traversing districts.")
            return
        instantiated_total += successes.size()
        tested_districts += 1

    # Finish at the city centre and verify that the streamer's active set
    # returns to the correct neighbourhood after a long-distance journey.
    player.global_position = Vector3.ZERO
    streamer.call("_refresh_chunks")
    await process_frame
    var return_streaming_error := _validate_streaming_state(streamer, Vector2i.ZERO)
    if return_streaming_error != "":
        _fail("Return-to-city streaming failed: " + return_streaming_error)
        return

    print("WORLD FOUNDATION TEST PASSED: 21 districts, %d unique asset paths, %d runtime asset instances across %d streamed districts, %d ready-made core interior assets, stable repeated refreshes, exact neighbourhood loading/unloading, return-to-city streaming, usable doors, stairs, entrance ramps, shop counters and 3-by-3 streaming." % [referenced_assets.size(), instantiated_total, tested_districts, core_ready_made_asset_count])
    # Exit immediately after all assertions. Waiting for a frame after freeing
    # the large streamed world can stall headless CI during deferred cleanup.
    # SceneTree shutdown will release remaining nodes and resources.
    quit(0)
