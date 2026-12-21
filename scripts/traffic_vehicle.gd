extends Node3D
class_name TrafficVehicle

@export var travel_axis: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var cruise_speed: float = 9.0
@export var lane_offset: float = 2.0
@export var paint: Color = Color(0.72, 0.16, 0.10)
@export var vehicle_kind: String = "Sedan"

var route_limit: float = 76.0
var wheel_nodes: Array[MeshInstance3D] = []
var body_root: Node3D

func _ready() -> void:
    travel_axis = travel_axis.normalized()
    _build_vehicle()
    if travel_axis.x > 0.5:
        rotation.y = -PI * 0.5
    elif travel_axis.x < -0.5:
        rotation.y = PI * 0.5
    elif travel_axis.z > 0.5:
        rotation.y = PI
    else:
        rotation.y = 0.0

func _process(delta: float) -> void:
    global_position += travel_axis * cruise_speed * delta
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

func _build_vehicle() -> void:
    body_root = Node3D.new()
    add_child(body_root)
    var body_material := _material(paint, 0.32, 0.18)
    var glass := _material(Color(0.045, 0.10, 0.14), 0.18, 0.35)
    var rubber := _material(Color(0.025, 0.028, 0.03), 0.95)
    var metal := _material(Color(0.62, 0.64, 0.65), 0.24, 0.72)
    _box(body_root, "Chassis", Vector3(0.0, 0.62, 0.0), Vector3(2.0, 0.48, 4.25), body_material)
    _box(body_root, "Cabin", Vector3(0.0, 1.02, 0.18), Vector3(1.72, 0.68, 2.25), body_material)
    _box(body_root, "Windscreen", Vector3(0.0, 1.05, -0.96), Vector3(1.52, 0.48, 0.045), glass)
    _box(body_root, "RearGlass", Vector3(0.0, 1.05, 1.30), Vector3(1.48, 0.44, 0.045), glass)
    _box(body_root, "FrontBumper", Vector3(0.0, 0.40, -2.13), Vector3(1.92, 0.16, 0.14), metal)
    _box(body_root, "RearBumper", Vector3(0.0, 0.40, 2.13), Vector3(1.92, 0.16, 0.14), metal)
    for side in [-1.0, 1.0]:
        for axle in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.32
            wheel_mesh.bottom_radius = 0.32
            wheel_mesh.height = 0.20
            wheel.mesh = wheel_mesh
            wheel.rotation.z = PI * 0.5
            wheel.position = Vector3(side * 0.96, 0.34, axle)
            wheel.material_override = rubber
            body_root.add_child(wheel)
            wheel_nodes.append(wheel)
    for side in [-1.0, 1.0]:
        _box(body_root, "Headlamp", Vector3(side * 0.69, 0.67, -2.14), Vector3(0.34, 0.18, 0.06), _material(Color(0.96,0.88,0.62),0.22,0.15))
        _box(body_root, "TailLamp", Vector3(side * 0.69, 0.67, 2.14), Vector3(0.30, 0.17, 0.06), _material(Color(0.68,0.045,0.025),0.3))
    if vehicle_kind == "Taxi":
        _box(body_root, "TaxiRoofSign", Vector3(0.0, 1.42, 0.0), Vector3(0.48, 0.13, 0.30), _material(Color(0.95,0.72,0.08),0.5))
    elif vehicle_kind == "Van":
        _box(body_root, "VanCargo", Vector3(0.0, 1.04, 0.36), Vector3(1.82, 0.76, 2.25), body_material)
    elif vehicle_kind == "Bus":
        _box(body_root, "BusBody", Vector3(0.0, 1.20, 0.0), Vector3(2.35, 1.55, 6.7), body_material)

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
