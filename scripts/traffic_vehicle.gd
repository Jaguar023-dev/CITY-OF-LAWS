extends AnimatableBody3D
class_name TrafficVehicle

@export var travel_axis: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var cruise_speed: float = 9.0
@export var lane_offset: float = 2.0
@export var paint: Color = Color(0.72, 0.16, 0.10)
@export var vehicle_kind: String = "Sedan"

var route_limit: float = 76.0
var wheel_nodes: Array[Node3D] = []
var using_external_model: bool = false
var body_root: Node3D
var engine_player: AudioStreamPlayer3D

func _ready() -> void:
    travel_axis = travel_axis.normalized()
    collision_layer = 2
    collision_mask = 3
    _build_vehicle()
    _add_vehicle_collision()
    engine_player = AudioStreamPlayer3D.new()
    engine_player.name = "EngineAudio"
    engine_player.volume_db = -24.0
    engine_player.max_distance = 34.0
    var engine_path := "res://assets/audio/vehicle_engine.wav"
    if ResourceLoader.exists(engine_path):
        engine_player.stream = load(engine_path)
        engine_player.finished.connect(_loop_engine)
        engine_player.play()
    add_child(engine_player)
    if using_external_model:
        if travel_axis.x > 0.5:
            rotation.y = PI * 0.5
        elif travel_axis.x < -0.5:
            rotation.y = -PI * 0.5
        elif travel_axis.z > 0.5:
            rotation.y = 0.0
        else:
            rotation.y = PI
    else:
        if travel_axis.x > 0.5:
            rotation.y = -PI * 0.5
        elif travel_axis.x < -0.5:
            rotation.y = PI * 0.5
        elif travel_axis.z > 0.5:
            rotation.y = PI
        else:
            rotation.y = 0.0

func _physics_process(delta: float) -> void:
    var collision := move_and_collide(travel_axis * cruise_speed * delta)
    if collision != null:
        # Traffic must not pass through the player, buildings or other solid bodies.
        # Turn around on impact so a vehicle does not remain permanently wedged.
        travel_axis = -travel_axis
        _update_heading()
    var coordinate := global_position.x if absf(travel_axis.x) > 0.5 else global_position.z
    if coordinate > route_limit:
        if absf(travel_axis.x) > 0.5:
            global_position.x = -route_limit
        else:
            global_position.z = -route_limit
    elif coordinate < -route_limit:
        if absf(travel_axis.x) > 0.5:
            global_position.x = route_limit
        else:
            global_position.z = route_limit
    for wheel in wheel_nodes:
        wheel.rotate_x(delta * cruise_speed / 0.32)

func _loop_engine() -> void:
    if engine_player != null and engine_player.stream != null:
        engine_player.play()

func _add_vehicle_collision() -> void:
    var collision := CollisionShape3D.new()
    collision.name = "VehicleCollision"
    var shape := BoxShape3D.new()
    if vehicle_kind == "Bus":
        shape.size = Vector3(2.5, 2.8, 7.0)
    elif vehicle_kind == "Truck":
        shape.size = Vector3(2.5, 2.7, 6.0)
    else:
        shape.size = Vector3(2.15, 1.9, 4.7)
    collision.shape = shape
    collision.position.y = shape.size.y * 0.5
    add_child(collision)

func _update_heading() -> void:
    if travel_axis.x > 0.5:
        rotation.y = PI * 0.5 if using_external_model else -PI * 0.5
    elif travel_axis.x < -0.5:
        rotation.y = -PI * 0.5 if using_external_model else PI * 0.5
    elif travel_axis.z > 0.5:
        rotation.y = 0.0 if using_external_model else PI
    else:
        rotation.y = PI if using_external_model else 0.0

func _build_vehicle() -> void:
    if _build_external_vehicle():
        return
    body_root = Node3D.new()
    add_child(body_root)
    var body_material := _material(paint, 0.28, 0.22)
    var glass := _material(Color(0.035, 0.085, 0.12), 0.16, 0.28)
    var rubber := _material(Color(0.018, 0.020, 0.022), 0.96)
    var alloy := _material(Color(0.48, 0.52, 0.55), 0.24, 0.78)
    var trim := _material(Color(0.10, 0.115, 0.12), 0.52, 0.25)
    var chrome := _material(Color(0.68, 0.70, 0.69), 0.22, 0.82)

    # Rounded continuous lower body and raised cabin replace the old stack of boxes.
    var chassis := MeshInstance3D.new()
    var chassis_mesh := CapsuleMesh.new()
    chassis_mesh.radius = 0.86
    chassis_mesh.height = 4.15
    chassis.mesh = chassis_mesh
    chassis.rotation.x = PI * 0.5
    chassis.scale = Vector3(1.08, 0.78, 1.0)
    chassis.position = Vector3(0.0, 0.61, 0.0)
    chassis.material_override = body_material
    body_root.add_child(chassis)

    var cabin := MeshInstance3D.new()
    var cabin_mesh := CapsuleMesh.new()
    cabin_mesh.radius = 0.64
    cabin_mesh.height = 2.35
    cabin.mesh = cabin_mesh
    cabin.rotation.x = PI * 0.5
    cabin.scale = Vector3(0.94, 0.68, 1.0)
    cabin.position = Vector3(0.0, 1.13, 0.16)
    cabin.material_override = body_material
    body_root.add_child(cabin)

    # Windscreens, side glazing, pillars and door seams.
    _box(body_root, "FrontWindscreen", Vector3(0.0, 1.25, -0.91), Vector3(1.22, 0.48, 0.045), glass)
    _box(body_root, "RearWindscreen", Vector3(0.0, 1.25, 1.22), Vector3(1.18, 0.43, 0.045), glass)
    for side in [-1.0, 1.0]:
        _box(body_root, "FrontSideWindow", Vector3(side * 0.665, 1.27, -0.38), Vector3(0.035, 0.42, 0.78), glass)
        _box(body_root, "RearSideWindow", Vector3(side * 0.665, 1.27, 0.56), Vector3(0.035, 0.40, 0.72), glass)
        _box(body_root, "WindowPillar", Vector3(side * 0.69, 1.27, 0.10), Vector3(0.055, 0.52, 0.07), trim)
        _box(body_root, "DoorSeamFront", Vector3(side * 0.83, 0.72, -0.22), Vector3(0.018, 0.52, 0.018), trim)
        _box(body_root, "DoorSeamRear", Vector3(side * 0.83, 0.72, 0.72), Vector3(0.018, 0.52, 0.018), trim)
        _box(body_root, "DoorHandle", Vector3(side * 0.86, 0.91, 0.18), Vector3(0.035, 0.045, 0.16), chrome)
        _box(body_root, "SideMirror", Vector3(side * 0.91, 1.28, -0.83), Vector3(0.16, 0.12, 0.22), trim)

    _box(body_root, "FrontBumper", Vector3(0.0, 0.39, -2.03), Vector3(1.75, 0.15, 0.16), trim)
    _box(body_root, "RearBumper", Vector3(0.0, 0.39, 2.03), Vector3(1.75, 0.15, 0.16), trim)
    _box(body_root, "FrontGrille", Vector3(0.0, 0.65, -2.02), Vector3(0.72, 0.22, 0.045), trim)
    _box(body_root, "GrilleChrome", Vector3(0.0, 0.65, -2.05), Vector3(0.46, 0.025, 0.02), chrome)
    _box(body_root, "FrontPlate", Vector3(0.0, 0.43, -2.12), Vector3(0.42, 0.13, 0.025), chrome)
    _box(body_root, "RearPlate", Vector3(0.0, 0.48, 2.08), Vector3(0.42, 0.13, 0.025), chrome)

    for side in [-1.0, 1.0]:
        _box(body_root, "Headlamp", Vector3(side * 0.67, 0.72, -1.94), Vector3(0.36, 0.17, 0.06), _material(Color(0.96,0.89,0.68),0.18,0.08))
        _box(body_root, "TailLamp", Vector3(side * 0.68, 0.70, 1.94), Vector3(0.28, 0.20, 0.07), _material(Color(0.72,0.035,0.025),0.24))
        _box(body_root, "LowerSideTrim", Vector3(side * 0.82, 0.43, 0.0), Vector3(0.045, 0.075, 2.55), chrome)

    for side in [-1.0, 1.0]:
        for axle in [-1.32, 1.32]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.32
            wheel_mesh.bottom_radius = 0.32
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation.z = PI * 0.5
            wheel.position = Vector3(side * 0.91, 0.34, axle)
            wheel.material_override = rubber
            body_root.add_child(wheel)
            var rim := MeshInstance3D.new()
            var rim_mesh := CylinderMesh.new()
            rim_mesh.top_radius = 0.19
            rim_mesh.bottom_radius = 0.19
            rim_mesh.height = 0.235
            rim.mesh = rim_mesh
            rim.rotation.z = PI * 0.5
            rim.material_override = alloy
            wheel.add_child(rim)
            var hub := MeshInstance3D.new()
            var hub_mesh := CylinderMesh.new()
            hub_mesh.top_radius = 0.075
            hub_mesh.bottom_radius = 0.075
            hub_mesh.height = 0.245
            hub.mesh = hub_mesh
            hub.rotation.z = PI * 0.5
            hub.material_override = chrome
            wheel.add_child(hub)
            wheel_nodes.append(wheel)

    if vehicle_kind == "Taxi":
        _box(body_root, "TaxiRoofSign", Vector3(0.0, 1.64, 0.12), Vector3(0.48, 0.13, 0.30), _material(Color(0.95,0.72,0.08),0.5))
    elif vehicle_kind == "Van":
        _box(body_root, "VanCargoBody", Vector3(0.0, 1.12, 0.42), Vector3(1.82, 1.05, 2.65), body_material)
        _box(body_root, "VanSideGlassLeft", Vector3(-0.925, 1.42, 0.25), Vector3(0.035, 0.38, 1.0), glass)
        _box(body_root, "VanSideGlassRight", Vector3(0.925, 1.42, 0.25), Vector3(0.035, 0.38, 1.0), glass)
    elif vehicle_kind == "Bus":
        _box(body_root, "BusBody", Vector3(0.0, 1.32, 0.0), Vector3(2.25, 1.75, 6.1), body_material)
        for window_z in [-2.2, -1.1, 0.0, 1.1, 2.2]:
            for side in [-1.0, 1.0]:
                _box(body_root, "BusPassengerWindow", Vector3(side * 1.13, 1.65, window_z), Vector3(0.035, 0.72, 0.82), glass)

func _build_external_vehicle() -> bool:
    var folder := "res://assets/external/vehicles"
    var files := DirAccess.get_files_at(folder)
    if files.is_empty():
        return false

    # Higher-detail CC0 sedan for the main road-traffic class. Existing
    # role-specific fleet models remain available for taxis, police, buses and vans.
    if vehicle_kind.to_lower() in ["sedan", "hatchback"] and ResourceLoader.exists(folder.path_join("realistic-modern-car.glb")):
        var realistic_scene := load(folder.path_join("realistic-modern-car.glb")) as PackedScene
        if realistic_scene != null:
            var realistic_model := realistic_scene.instantiate() as Node3D
            if realistic_model != null:
                body_root = Node3D.new()
                body_root.name = "RealisticCC0Vehicle"
                add_child(body_root)
                body_root.add_child(realistic_model)
                _fit_vehicle_model(realistic_model)
                using_external_model = true
                return true

    var wanted := "sedan"
    match vehicle_kind.to_lower():
        "taxi":
            wanted = "taxi"
        "police":
            wanted = "police"
        "hatchback":
            wanted = "hatchback"
        "suv":
            wanted = "suv"
        "pickup":
            wanted = "pickup"
        "van":
            wanted = "delivery-van"
        "truck":
            wanted = "box-truck"
        "bus":
            wanted = "city-bus"

    var chosen := ""
    for file_name in files:
        var lower_name := file_name.to_lower()
        if lower_name.ends_with(".glb") and lower_name.contains(wanted):
            chosen = file_name
            break
    if chosen.is_empty():
        for file_name in files:
            if file_name.to_lower().ends_with("sedan-01.glb"):
                chosen = file_name
                break
    if chosen.is_empty():
        return false

    var packed := load(folder.path_join(chosen)) as PackedScene
    if packed == null:
        push_warning("Could not load external vehicle model: " + chosen)
        return false

    body_root = Node3D.new()
    body_root.name = "ExternalVehicleModel"
    add_child(body_root)
    var model := packed.instantiate() as Node3D
    if model == null:
        push_warning("External vehicle root is not Node3D: " + chosen)
        body_root.queue_free()
        body_root = null
        return false
    body_root.add_child(model)
    _fit_vehicle_model(model)
    _collect_wheels(model)
    using_external_model = true
    return true


func _fit_vehicle_model(model: Node3D) -> void:
    var bounds := AABB()
    var found := false
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        var instance := mesh as MeshInstance3D
        var local_bounds := instance.get_aabb()
        for corner_index in range(8):
            var point := body_root.to_local(instance.to_global(local_bounds.get_endpoint(corner_index)))
            if not found:
                bounds = AABB(point, Vector3.ZERO)
                found = true
            else:
                bounds = bounds.expand(point)
    if not found or maxf(bounds.size.x, bounds.size.z) < 0.01:
        push_warning("Vehicle model has no measurable mesh bounds.")
        return
    var factor := 4.35 / maxf(bounds.size.x, bounds.size.z)
    model.scale *= factor
    model.position.y -= bounds.position.y * factor

func _collect_wheels(node: Node) -> void:
    if node.name in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
        if node is Node3D:
            wheel_nodes.append(node as Node3D)
    for child in node.get_children():
        _collect_wheels(child)


func _box(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material
