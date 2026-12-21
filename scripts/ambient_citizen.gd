extends Node3D
class_name AmbientCitizen

@export var citizen_name: String = "Citizen"
@export var occupation: String = "Resident"
@export var home_position: Vector3 = Vector3.ZERO
@export var work_position: Vector3 = Vector3(12.0, 0.0, 0.0)
@export var leisure_position: Vector3 = Vector3(0.0, 0.0, 12.0)
@export var skin_color: Color = Color(0.30, 0.18, 0.12)
@export var clothing_color: Color = Color(0.16, 0.28, 0.32)
@export var walking_speed: float = 1.15

var city_hour: float = 8.0
var destination: Vector3
var active_near_player: bool = false
var idle_phase: float = 0.0
var body_visual: Node3D

func _ready() -> void:
    add_to_group("ambient_citizens")
    name = "Citizen_" + citizen_name.replace(" ", "")
    destination = work_position
    _build_visual()

func set_city_hour(hour: float) -> void:
    city_hour = hour
    if city_hour >= 6.0 and city_hour < 18.0:
        destination = work_position
    elif city_hour >= 18.0 and city_hour < 22.0:
        destination = leisure_position
    else:
        destination = home_position

func _process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    active_near_player = global_position.distance_squared_to(player.global_position) < 3600.0
    if not active_near_player:
        return
    idle_phase += delta
    var offset := destination - global_position
    offset.y = 0.0
    if offset.length() > 0.55:
        var direction := offset.normalized()
        global_position += direction * walking_speed * delta
        look_at(global_position + direction, Vector3.UP)
        if body_visual != null:
            body_visual.position.y = absf(sin(idle_phase * 7.0)) * 0.035
            body_visual.rotation.z = sin(idle_phase * 7.0) * 0.025
    else:
        if body_visual != null:
            body_visual.position.y = sin(idle_phase * 1.7) * 0.012
            body_visual.rotation.z = 0.0

func _build_visual() -> void:
    body_visual = Node3D.new()
    body_visual.name = "CitizenAppearance"
    add_child(body_visual)
    var skin := _material(skin_color)
    var clothes := _material(clothing_color)
    var trousers := _material(Color(0.12, 0.14, 0.16))
    var shoes := _material(Color(0.035, 0.04, 0.045))
    _capsule(body_visual, "Torso", Vector3(0.0, 1.12, 0.0), 0.25, 0.68, clothes)
    _capsule(body_visual, "Legs", Vector3(0.0, 0.43, 0.0), 0.19, 0.72, trousers)
    _capsule(body_visual, "Neck", Vector3(0.0, 1.55, 0.0), 0.075, 0.16, skin)
    _sphere(body_visual, "Head", Vector3(0.0, 1.73, 0.0), 0.17, skin, Vector3(0.9, 1.12, 0.9))
    _sphere(body_visual, "Hair", Vector3(0.0, 1.84, 0.015), 0.17, _material(Color(0.035,0.027,0.022)), Vector3(0.95,0.55,0.95))
    for side in [-1.0, 1.0]:
        _capsule(body_visual, "Arm", Vector3(side * 0.29, 1.10, 0.0), 0.075, 0.55, clothes)
        _box(body_visual, "Shoe", Vector3(side * 0.12, 0.08, -0.045), Vector3(0.20,0.13,0.32), shoes)
    var label := Label3D.new()
    label.text = citizen_name + " · " + occupation
    label.position = Vector3(0.0, 2.12, 0.0)
    label.font_size = 22
    label.pixel_size = 0.006
    label.modulate = Color(0.95, 0.91, 0.80, 0.0)
    label.name = "IdentityLabel"
    body_visual.add_child(label)

func _capsule(parent: Node3D, part_name: String, pos: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := CapsuleMesh.new()
    shape.radius = radius
    shape.height = height
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _sphere(parent: Node3D, part_name: String, pos: Vector3, radius: float, material: Material, size: Vector3 = Vector3.ONE) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := SphereMesh.new()
    shape.radius = radius
    shape.height = radius * 2.0
    mesh.mesh = shape
    mesh.scale = size
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _box(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material
