extends CharacterBody3D
class_name AirportGroundVehicle
## Low-cost kinematic airport service vehicle following a registered apron route.
## Routes are restricted to apron/service lanes; the runway is a hard no-entry zone.

var asset_path: String = ""
var service_label: String = "AirportServiceVehicle"
var route_points: Array[Vector3] = []
var route_index: int = 0
var cruise_speed: float = 3.0
var blocked_seconds: float = 0.0
var model_root: Node3D

func configure(path: String, label: String, route: Array, speed: float) -> void:
    asset_path = path
    service_label = label
    cruise_speed = maxf(0.5, speed)
    route_points.clear()
    for point in route:
        if typeof(point) == TYPE_VECTOR3:
            var route_point: Vector3 = point
            route_points.append(route_point)

func _ready() -> void:
    name = service_label
    add_to_group("airport_ground_vehicles")
    collision_layer = 4
    collision_mask = 3
    floor_snap_length = 0.35
    safe_margin = 0.05
    max_slides = 4
    var shape := CollisionShape3D.new()
    shape.name = "GroundVehicleCollision"
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.78
    capsule.height = 1.8
    shape.shape = capsule
    shape.position.y = 0.9
    add_child(shape)
    if ResourceLoader.exists(asset_path):
        var packed := load(asset_path) as PackedScene
        if packed != null:
            model_root = packed.instantiate() as Node3D
            if model_root != null:
                model_root.name = "GroundServiceModel"
                model_root.scale = Vector3.ONE * 0.9
                add_child(model_root)
    if route_points.size() > 1:
        route_index = 1

func _physics_process(delta: float) -> void:
    if route_points.size() < 2:
        velocity = Vector3.ZERO
        return
    var target := route_points[route_index]
    if target.z < -410.0:
        velocity = Vector3.ZERO
        return
    var offset := target - global_position
    offset.y = 0.0
    if offset.length() < 2.0:
        route_index = (route_index + 1) % route_points.size()
        target = route_points[route_index]
        offset = target - global_position
        offset.y = 0.0
    var direction := offset.normalized()
    if direction.length_squared() > 0.01:
        velocity.x = move_toward(velocity.x, direction.x * cruise_speed, delta * 4.0)
        velocity.z = move_toward(velocity.z, direction.z * cruise_speed, delta * 4.0)
        rotation.y = atan2(-direction.x, -direction.z)
    if not is_on_floor():
        velocity.y -= 9.8 * delta
    else:
        velocity.y = 0.0
    move_and_slide()
    if is_on_wall():
        blocked_seconds += delta
        if blocked_seconds > 2.0:
            velocity.x = 0.0
            velocity.z = 0.0
    else:
        blocked_seconds = 0.0
