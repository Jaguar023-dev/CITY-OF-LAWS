extends CharacterBody3D
class_name AmbientTrafficVehicle

@export var route_points: Array[Vector3] = []
@export var route_index: int = 0
@export var travel_axis: Vector3 = Vector3.FORWARD
@export var cruise_speed: float = 7.0

var current_speed: float = 7.0
var blocked_timer: float = 0.0

func _ready() -> void:
    collision_layer = 2
    # Collide with the player and static world geometry, not with the other
    # 199 ambient cars. This avoids a costly traffic-pile-up simulation.
    collision_mask = 1
    floor_snap_length = 0.22
    floor_max_angle = deg_to_rad(38.0)
    safe_margin = 0.025
    max_slides = 4
    current_speed = cruise_speed

func _physics_process(delta: float) -> void:
    if route_points.size() < 2:
        velocity = Vector3.ZERO
        return
    var target := route_points[route_index % route_points.size()]
    var offset := target - global_position
    offset.y = 0.0
    if offset.length() < 3.0:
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
        current_speed = move_toward(current_speed, cruise_speed, delta * 2.0)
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
