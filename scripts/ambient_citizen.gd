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
var conversation_partner: AmbientCitizen
var conversation_timer: float = 0.0
var conversation_search_clock: float = 0.0
var speech_bubble: Label3D
var speech_phase: float = 0.0
var animation_player: AnimationPlayer

func _ready() -> void:
    add_to_group("ambient_citizens")
    name = "Citizen_" + citizen_name.replace(" ", "")
    destination = work_position
    _build_visual()
    _build_speech_bubble()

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
    if _update_conversation(delta):
        return
    conversation_search_clock += delta
    if conversation_search_clock >= 2.5:
        conversation_search_clock = 0.0
        _try_start_conversation()
    var offset := destination - global_position
    offset.y = 0.0
    if offset.length() > 0.55:
        var direction := offset.normalized()
        global_position += direction * walking_speed * delta
        look_at(global_position + direction, Vector3.UP)
        if body_visual != null:
            body_visual.position.y = absf(sin(idle_phase * 7.0)) * 0.035
            body_visual.rotation.z = sin(idle_phase * 7.0) * 0.025
        _play_character_animation("Walk")
    else:
        if body_visual != null:
            body_visual.position.y = sin(idle_phase * 1.7) * 0.012
            body_visual.rotation.z = 0.0
        _play_character_animation("Idle")

func _build_visual() -> void:
    # Deterministic per-person variation: residents keep their appearance between visits.
    var appearance_rng := RandomNumberGenerator.new()
    appearance_rng.seed = abs(hash(citizen_name)) + 17391
    if _build_imported_visual(appearance_rng):
        return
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
    for side in [-1.0, 1.0]:
        _capsule(body_visual, "TrouserLeg", Vector3(side * 0.105, 0.48, 0.0), 0.092, 0.62, trousers)
        _box(body_visual, "Shoe", Vector3(side * 0.11, 0.075, -0.055), Vector3(0.19, 0.12, 0.31), shoes)
    _capsule(body_visual, "Torso", Vector3(0.0, 1.12, 0.0), 0.235 * body_width, 0.68, clothes)
    _sphere(body_visual, "Chest", Vector3(0.0, 1.34, -0.015), 0.225 * body_width, clothes, Vector3(1.12, 0.70, 0.78))
    _box(body_visual, "ShirtFront", Vector3(0.0, 1.17, -0.218), Vector3(0.035, 0.40, 0.012), trim)
    _box(body_visual, "ChestPocket", Vector3(0.135, 1.28, -0.195), Vector3(0.075, 0.09, 0.018), accent)
    _capsule(body_visual, "Neck", Vector3(0.0, 1.55, 0.0), 0.068, 0.16, skin)
    _sphere(body_visual, "Head", Vector3(0.0, 1.74, 0.0), 0.165 * head_scale, skin, Vector3(0.91, 1.12, 0.92))
    _sphere(body_visual, "Hair", Vector3(0.0, 1.85, 0.012), 0.168 * head_scale, hair, Vector3(0.98, 0.55, 0.98))
    for side in [-1.0, 1.0]:
        var eye_x: float = float(side) * 0.061 * head_scale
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
func _build_imported_visual(appearance_rng: RandomNumberGenerator) -> bool:
    var asset_directory := "res://assets/external/people"
    var files := DirAccess.get_files_at(asset_directory)
    var available: Array[String] = []
    for file_name in files:
        if file_name.to_lower().ends_with(".glb"):
            available.append(file_name)
    if available.is_empty():
        return false

    # Match the visible character to the resident's actual role instead of
    # assigning a random uniform to everyone. Use deterministic variation for
    # roles with more than one suitable everyday model.
    var role := occupation.to_lower()
    var preferred: Array[String] = []
    if role.contains("nurse") or role.contains("doctor") or role.contains("medical"):
        preferred = ["doctor.glb"]
    elif role.contains("construction") or role.contains("mechanic"):
        preferred = ["construction-worker.glb", "casual-man.glb"]
    elif role.contains("security") or role.contains("police") or role.contains("guard"):
        preferred = ["soldier.glb", "business-man.glb"]
    elif role.contains("office") or role.contains("clerk") or role.contains("manager"):
        preferred = ["business-man.glb", "business-woman.glb"]
    elif role.contains("student") or role.contains("runner"):
        preferred = ["runner-woman.glb", "casual-man.glb", "casual-woman.glb"]
    elif role.contains("vendor") or role.contains("shop") or role.contains("taxi") or role.contains("delivery"):
        preferred = ["casual-man.glb", "casual-woman.glb"]
    else:
        preferred = ["casual-man.glb", "casual-woman.glb", "business-man.glb", "business-woman.glb"]

    var suitable: Array[String] = []
    for candidate in preferred:
        if available.has(candidate):
            suitable.append(candidate)
    if suitable.is_empty():
        available.sort()
        suitable = available
    var selected_file := suitable[appearance_rng.randi_range(0, suitable.size() - 1)]
    var packed_character := load(asset_directory + "/" + selected_file) as PackedScene
    if packed_character == null:
        push_warning("Could not load external citizen model: " + selected_file)
        return false
    var imported_character := packed_character.instantiate() as Node3D
    if imported_character == null:
        push_warning("External citizen model has no Node3D root: " + selected_file)
        return false
    body_visual = Node3D.new()
    body_visual.name = "CitizenAppearance"
    add_child(body_visual)
    imported_character.name = "ImportedHuman"
    # The source pack faces +Z; the city actor's forward direction is -Z.
    imported_character.rotation.y = PI
    body_visual.add_child(imported_character)
    animation_player = imported_character.find_child("AnimationPlayer", true, false) as AnimationPlayer
    _play_character_animation("Idle")
    return true

func _play_character_animation(requested_name: String) -> void:
    if animation_player == null:
        return
    for animation_name in animation_player.get_animation_list():
        if animation_name.to_lower() == requested_name.to_lower():
            if animation_player.current_animation != animation_name:
                animation_player.play(animation_name)
            return

func _build_speech_bubble() -> void:
    speech_bubble = Label3D.new()
    speech_bubble.name = "ConversationBubble"
    speech_bubble.position = Vector3(0.0, 2.28, 0.0)
    speech_bubble.font_size = 26
    speech_bubble.pixel_size = 0.0045
    speech_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech_bubble.modulate = Color(1.0, 0.96, 0.82)
    speech_bubble.outline_size = 8
    speech_bubble.outline_modulate = Color(0.04, 0.05, 0.06, 0.95)
    speech_bubble.visible = false
    body_visual.add_child(speech_bubble)

func _try_start_conversation() -> void:
    if conversation_partner != null:
        return
    # Only the lower instance ID initiates a pair, preventing duplicate conversations.
    for candidate in get_tree().get_nodes_in_group("ambient_citizens"):
        if candidate == self or not candidate is AmbientCitizen:
            continue
        var other := candidate as AmbientCitizen
        if get_instance_id() >= other.get_instance_id() or other.conversation_partner != null:
            continue
        var distance := global_position.distance_to(other.global_position)
        if distance >= 2.0 and distance <= 4.2:
            conversation_partner = other
            other.conversation_partner = self
            conversation_timer = 7.0
            other.conversation_timer = 7.0
            speech_phase = 0.0
            other.speech_phase = 1.2
            return

func _update_conversation(delta: float) -> bool:
    if conversation_partner == null or not is_instance_valid(conversation_partner):
        conversation_partner = null
        conversation_timer = 0.0
        speech_bubble.visible = false
        return false
    if global_position.distance_to(conversation_partner.global_position) > 5.0:
        conversation_partner.conversation_partner = null
        conversation_partner.speech_bubble.visible = false
        conversation_partner = null
        speech_bubble.visible = false
        return false
    conversation_timer -= delta
    speech_phase += delta
    var other_position := conversation_partner.global_position
    look_at(Vector3(other_position.x, global_position.y, other_position.z), Vector3.UP)
    # Citizens take turns speaking; the floating subtitle is visible only during a line.
    var speaking := fposmod(speech_phase, 3.2) < 1.65
    speech_bubble.visible = speaking
    if speaking:
        var lines := ["Morning! How is work?", "The city is busy today.", "Have you heard the news?", "See you around."]
        speech_bubble.text = lines[int(abs(hash(citizen_name)) + int(speech_phase * 0.5)) % lines.size()]
    if conversation_timer <= 0.0:
        conversation_partner.conversation_partner = null
        conversation_partner.speech_bubble.visible = false
        conversation_partner = null
        speech_bubble.visible = false
    return true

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
