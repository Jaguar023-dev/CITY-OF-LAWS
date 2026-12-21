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
    # Deterministic per-person variation: residents keep their appearance between visits.
    var appearance_rng := RandomNumberGenerator.new()
    appearance_rng.seed = abs(hash(citizen_name)) + 17391
    body_visual = Node3D.new()
    body_visual.name = "CitizenAppearance"
    add_child(body_visual)
    var height_scale := appearance_rng.randf_range(0.94, 1.07)
    var body_width := appearance_rng.randf_range(0.90, 1.12)
    var head_scale := appearance_rng.randf_range(0.92, 1.06)
    body_visual.scale = Vector3(body_width, height_scale, body_width)
    var skin := _material(skin_color)
    var clothes := _material(clothing_color)
    var trim := _material(clothing_color.darkened(0.28))
    var trousers := _material(Color(0.10, 0.115, 0.13).lerp(clothing_color, 0.12))
    var shoes := _material(Color(0.025, 0.028, 0.032))
    var hair_color := Color(0.025, 0.018, 0.014)
    if appearance_rng.randf() > 0.72:
        hair_color = Color(0.12, 0.075, 0.045)
    var hair := _material(hair_color)
    var eye_white := _material(Color(0.78, 0.72, 0.62))
    var iris := _material(Color(0.075, 0.035, 0.018))
    var accent := _material(clothing_color.lightened(0.16))
    for side: float in [-1.0, 1.0]:
        _capsule(body_visual, "TrouserLeg", Vector3(side * 0.105, 0.48, 0.0), 0.092, 0.62, trousers)
        _box(body_visual, "Shoe", Vector3(side * 0.11, 0.075, -0.055), Vector3(0.19, 0.12, 0.31), shoes)
    _capsule(body_visual, "Torso", Vector3(0.0, 1.12, 0.0), 0.235 * body_width, 0.68, clothes)
    _sphere(body_visual, "Chest", Vector3(0.0, 1.34, -0.015), 0.225 * body_width, clothes, Vector3(1.12, 0.70, 0.78))
    _box(body_visual, "ShirtFront", Vector3(0.0, 1.17, -0.218), Vector3(0.035, 0.40, 0.012), trim)
    _box(body_visual, "ChestPocket", Vector3(0.135, 1.28, -0.195), Vector3(0.075, 0.09, 0.018), accent)
    _capsule(body_visual, "Neck", Vector3(0.0, 1.55, 0.0), 0.068, 0.16, skin)
    _sphere(body_visual, "Head", Vector3(0.0, 1.74, 0.0), 0.165 * head_scale, skin, Vector3(0.91, 1.12, 0.92))
    _sphere(body_visual, "Hair", Vector3(0.0, 1.85, 0.012), 0.168 * head_scale, hair, Vector3(0.98, 0.55, 0.98))
    for side: float in [-1.0, 1.0]:
        var eye_x: float = side * 0.061 * head_scale
        _sphere(body_visual, "Ear", Vector3(side * 0.15 * head_scale, 1.745, 0.0), 0.034, skin, Vector3(0.65, 1.0, 0.72))
        _sphere(body_visual, "EyeWhite", Vector3(eye_x, 1.765, -0.145), 0.022, eye_white, Vector3(1.0, 0.72, 0.48))
        _sphere(body_visual, "Iris", Vector3(eye_x, 1.765, -0.161), 0.010, iris, Vector3(1.0, 1.0, 0.6))
        _box(body_visual, "Eyebrow", Vector3(eye_x, 1.802, -0.148), Vector3(0.055, 0.012, 0.014), hair)
        _capsule(body_visual, "UpperArm", Vector3(side * 0.285, 1.12, 0.0), 0.078, 0.42, clothes)
        _capsule(body_visual, "Forearm", Vector3(side * 0.30, 0.82, -0.015), 0.061, 0.34, skin)
        _sphere(body_visual, "Hand", Vector3(side * 0.30, 0.63, -0.02), 0.047, skin, Vector3(0.8, 1.15, 0.65))
    _capsule(body_visual, "Nose", Vector3(0.0, 1.735, -0.16), 0.018, 0.075, skin)
    _sphere(body_visual, "NoseTip", Vector3(0.0, 1.71, -0.178), 0.025, skin, Vector3(1.0, 0.75, 0.8))
    _box(body_visual, "Mouth", Vector3(0.0, 1.665, -0.151), Vector3(0.052, 0.009, 0.012), _material(Color(0.12, 0.045, 0.035)))
    var hair_style := appearance_rng.randi_range(0, 3)
    if hair_style == 1:
        _sphere(body_visual, "FullerHair", Vector3(0.0, 1.84, 0.005), 0.18 * head_scale, hair, Vector3(1.0, 0.78, 1.0))
    elif hair_style == 2:
        _sphere(body_visual, "HeadWrap", Vector3(0.0, 1.88, 0.005), 0.17 * head_scale, accent, Vector3(1.02, 0.40, 1.0))
    elif hair_style == 3:
        _box(body_visual, "CapBrim", Vector3(0.0, 1.87, -0.07), Vector3(0.27, 0.025, 0.19), hair)
    var label := Label3D.new()
    label.text = citizen_name + " · " + occupation
    label.position = Vector3(0.0, 2.15, 0.0)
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
