extends CharacterBody3D
class_name AmbientTrafficVehicle

@export var route_points: Array[Vector3] = []
@export var route_index: int = 0
@export var travel_axis: Vector3 = Vector3.FORWARD
@export var cruise_speed: float = 7.0
@export var is_bus: bool = false
@export var bus_stop_waypoint_indices: Array[int] = []
@export var bus_stop_id: String = ""

var current_speed: float = 7.0
var blocked_timer: float = 0.0
var forward_sensor: RayCast3D
var bus_dwell_timer: float = 0.0

func _ready() -> void:
    add_to_group("ambient_traffic_vehicle_actors")
    collision_layer = 2
    # Collide with the player and static world geometry, not with the other
    # 199 ambient cars. This avoids a costly traffic-pile-up simulation.
    collision_mask = 1
    floor_snap_length = 0.22
    floor_max_angle = deg_to_rad(38.0)
    safe_margin = 0.025
    max_slides = 4
    current_speed = cruise_speed
    forward_sensor = RayCast3D.new()
    forward_sensor.name = "TrafficFollowingSensor"
    forward_sensor.position = Vector3(0.0, 0.78, 0.0)
    forward_sensor.target_position = Vector3(0.0, 0.0, 10.0)
    forward_sensor.collision_mask = 7
    forward_sensor.collide_with_areas = false
    forward_sensor.add_exception(self)
    add_child(forward_sensor)

func _physics_process(delta: float) -> void:
    var signal_hold := false
    if route_points.size() < 2:
        velocity = Vector3.ZERO
        return
    var target := route_points[route_index % route_points.size()]
    var offset := target - global_position
    offset.y = 0.0
    if is_bus and bus_stop_waypoint_indices.has(route_index) and offset.length() < 2.8:
        current_speed = move_toward(current_speed, 0.0, delta * 12.0)
        velocity.x = travel_axis.x * current_speed
        velocity.z = travel_axis.z * current_speed
        if not is_on_floor():
            velocity.y -= 22.0 * delta
        else:
            velocity.y = minf(velocity.y, 0.0)
        move_and_slide()
        if current_speed <= 0.45:
            if bus_dwell_timer <= 0.0:
                var transit_manager := get_tree().get_first_node_in_group("transit_passenger_managers")
                if transit_manager != null and transit_manager.has_method("handle_bus_stop"):
                    transit_manager.call("handle_bus_stop", self)
            bus_dwell_timer += delta
            if bus_dwell_timer >= 5.0:
                route_index = (route_index + 1) % route_points.size()
                bus_dwell_timer = 0.0
        return
    elif is_bus:
        bus_dwell_timer = 0.0
    if global_position.length() < 150.0 and offset.length() < 5.0:
        var signal_controller := get_tree().get_first_node_in_group("city_traffic_signals")
        if signal_controller != null and not bool(signal_controller.call("is_green_for", travel_axis)):
            signal_hold = true
    # Switch at the waypoint, not several metres before it. The old 3 m
    # threshold cut diagonally across square corners and pushed cars outside
    # the actual 8 m street corridor in every streamed district.
    if offset.length() < 0.55 and not signal_hold:
        route_index = (route_index + 1) % route_points.size()
        target = route_points[route_index]
        offset = target - global_position
        offset.y = 0.0
    if offset.length_squared() > 0.01:
        travel_axis = offset.normalized()
        rotation.y = atan2(travel_axis.x, travel_axis.z)
    if blocked_timer > 0.0:
        blocked_timer = maxf(0.0, blocked_timer - delta)
        current_speed = move_toward(current_speed, 0.0, delta * 18.0)
    else:
        var desired_speed := 0.0 if signal_hold else cruise_speed
        if forward_sensor != null:
            forward_sensor.force_raycast_update()
            if forward_sensor.is_colliding():
                var obstacle_distance := global_position.distance_to(forward_sensor.get_collision_point())
                desired_speed = minf(desired_speed, maxf(0.0, (obstacle_distance - 3.0) * 1.35))
        var acceleration_rate := 11.0 if desired_speed < current_speed else 1.8
        current_speed = move_toward(current_speed, desired_speed, delta * acceleration_rate)
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = minf(velocity.y, 0.0)
    velocity.x = travel_axis.x * current_speed
    velocity.z = travel_axis.z * current_speed
    move_and_slide()
    for index in range(get_slide_collision_count()):
        var hit := get_slide_collision(index)
        if hit.get_normal().y < 0.45:
            blocked_timer = 0.8
            current_speed = 0.0
            break
