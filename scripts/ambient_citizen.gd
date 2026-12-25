extends CharacterBody3D
class_name AmbientCitizen

const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

@export var citizen_name: String = "Citizen"
@export var occupation: String = "Resident"
@export var home_position: Vector3 = Vector3.ZERO
@export var work_position: Vector3 = Vector3(12.0, 0.0, 0.0)
@export var leisure_position: Vector3 = Vector3(0.0, 0.0, 12.0)
@export var skin_color: Color = Color(0.30, 0.18, 0.12)
@export var clothing_color: Color = Color(0.16, 0.28, 0.32)
@export var walking_speed: float = 1.15
@export var enable_conversations: bool = true
@export var use_low_detail_model: bool = false

var city_hour: float = 8.0
var destination: Vector3
var active_near_player: bool = false
var idle_phase: float = 0.0
var body_visual: Node3D
var conversation_partner: AmbientCitizen
var conversation_timer: float = 0.0
var conversation_search_clock: float = 0.0
var speech_bubble: Label3D
var name_tag: Label3D
var current_animation_name: String = ""
var speech_phase: float = 0.0
var animation_player: AnimationPlayer
var voice_player: AudioStreamPlayer3D

func _ready() -> void:
    add_to_group("ambient_citizens")
    collision_layer = 4
    collision_mask = 5
    var body_collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.72
    body_collision.shape = capsule
    body_collision.position.y = 0.86
    add_child(body_collision)
    name = "Citizen_" + citizen_name.replace(" ", "")
    destination = work_position
    _build_visual()
    if body_visual == null:
        # A missing imported GLB must disable this citizen cleanly without
        # leaving an invisible collider or running conversation code.
        collision_layer = 0
        collision_mask = 0
        remove_from_group("ambient_citizens")
        set_process(false)
        set_physics_process(false)
        return
    _build_name_tag()
    _build_speech_bubble()
    voice_player = AudioStreamPlayer3D.new()
    voice_player.name = "CitizenVoice"
    voice_player.position.y = 1.0
    voice_player.volume_db = -6.0
    voice_player.max_distance = 24.0
    body_visual.add_child(voice_player)
    _build_interaction_area()

func set_city_hour(hour: float) -> void:
    city_hour = hour
    if city_hour >= 6.0 and city_hour < 18.0:
        destination = work_position
    elif city_hour >= 18.0 and city_hour < 22.0:
        destination = leisure_position
    else:
        destination = home_position

func _physics_process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var player_distance_squared := global_position.distance_squared_to(player.global_position)
    active_near_player = player_distance_squared < 3600.0
    if name_tag != null:
        name_tag.visible = player_distance_squared < 625.0
    if not active_near_player:
        return
    idle_phase += delta
    if _update_conversation(delta):
        return
    conversation_search_clock += delta
    if enable_conversations and conversation_search_clock >= 2.5:
        conversation_search_clock = 0.0
        _try_start_conversation()
    var offset := destination - global_position
    offset.y = 0.0
    if offset.length() > 0.55:
        var direction := offset.normalized()
        velocity.x = move_toward(velocity.x, direction.x * walking_speed, 5.5 * delta)
        velocity.z = move_toward(velocity.z, direction.z * walking_speed, 5.5 * delta)
        if not is_on_floor():
            velocity.y -= 18.0 * delta
        else:
            velocity.y = 0.0
        move_and_slide()
        look_at(global_position + direction, Vector3.UP)
        if body_visual != null:
            body_visual.position.y = absf(sin(idle_phase * 7.0)) * 0.035
            body_visual.rotation.z = sin(idle_phase * 7.0) * 0.025
        _play_character_animation("Walk")
    else:
        velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
        if not is_on_floor():
            velocity.y -= 18.0 * delta
        else:
            velocity.y = 0.0
        move_and_slide()
        if body_visual != null:
            body_visual.position.y = sin(idle_phase * 1.7) * 0.012
            body_visual.rotation.z = 0.0
        _play_character_animation("Idle")

func _build_visual() -> void:
    # Imported, textured and rigged human models are mandatory for city NPCs.
    # Never hide an import failure by substituting primitive capsule people.
    var appearance_rng := RandomNumberGenerator.new()
    appearance_rng.seed = abs(hash(citizen_name)) + 17391
    if _build_imported_visual(appearance_rng):
        return
    push_error("NPC model unavailable for %s (%s). Citizen disabled; primitive fallback is prohibited." % [citizen_name, occupation])
    visible = false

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
        preferred = ["doctor.glb", "business-woman.glb"]
    elif role.contains("mechanic") or role.contains("recovery") or role.contains("technician"):
        preferred = ["pit-crew-mechanic-lod1.glb" if use_low_detail_model else "pit-crew-mechanic-lod0.glb", "construction-worker.glb"]
    elif role.contains("road worker") or role.contains("engineer") or role.contains("construction"):
        preferred = ["road-worker-lod1.glb" if use_low_detail_model else "road-worker-lod0.glb", "construction-worker.glb"]
    elif role.contains("security") or role.contains("police") or role.contains("guard") or role.contains("military"):
        preferred = ["soldier.glb", "business-man.glb"]
    elif role.contains("teacher") or role.contains("office") or role.contains("clerk") or role.contains("manager"):
        preferred = ["business-woman.glb", "business-man.glb"]
    elif role.contains("student") or role.contains("runner"):
        preferred = ["runner-woman.glb", "casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb"]
    elif role.contains("vendor") or role.contains("trader") or role.contains("shop") or role.contains("taxi") or role.contains("driver") or role.contains("delivery"):
        preferred = ["casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb"]
    else:
        preferred = ["casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb", "business-man.glb", "business-woman.glb"]

    var suitable: Array[String] = []
    for candidate in preferred:
        if available.has(candidate):
            suitable.append(candidate)
    if suitable.is_empty():
        available.sort()
        suitable = available
    # Sorting makes seeded appearance selection stable across platforms.
    suitable.sort()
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
    _apply_clothing_variation(imported_character, clothing_color)
    _fit_npc_to_ground(imported_character)
    if use_low_detail_model:
        for geometry_node in imported_character.find_children("*", "GeometryInstance3D", true, false):
            (geometry_node as GeometryInstance3D).visibility_range_end = 210.0
    animation_player = imported_character.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if animation_player != null and not animation_player.get_animation_list().is_empty():
        _play_character_animation("Idle")
    return true

func _apply_clothing_variation(node: Node, tint: Color) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        var mesh_name := mesh_instance.name.to_lower()
        var clothing_mesh := false
        for token in ["shirt", "pants", "trouser", "jacket", "coat", "dress", "uniform", "suit", "cloth", "skirt"]:
            if mesh_name.contains(token):
                clothing_mesh = true
                break
        if clothing_mesh and mesh_instance.mesh != null and mesh_instance.mesh.get_rid().is_valid():
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var source_material := mesh_instance.get_active_material(surface_index)
                if source_material is StandardMaterial3D:
                    var varied := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
                    varied.albedo_color = varied.albedo_color.lerp(tint, 0.42)
                    mesh_instance.set_surface_override_material(surface_index, varied)
    for child in node.get_children():
        _apply_clothing_variation(child, tint)

func _fit_npc_to_ground(model: Node3D) -> void:
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y > 0.01:
        var factor := 1.76 / bounds.size.y
        model.scale *= factor
        model.position.y -= bounds.position.y * factor

func _play_character_animation(requested_name: String) -> void:
    if animation_player == null:
        return
    var aliases: Array[String] = []
    if requested_name.to_lower() == "idle":
        aliases.append("idle")
        aliases.append("stand")
        aliases.append("breath")
    else:
        aliases.append("walk")
        aliases.append("walking")
        aliases.append("locomotion")
    var selected := ""
    for alias in aliases:
        for animation_name in animation_player.get_animation_list():
            if animation_name.to_lower() == alias:
                selected = animation_name
                break
        if selected != "":
            break
    if selected == "":
        for alias in aliases:
            for animation_name in animation_player.get_animation_list():
                if animation_name.to_lower().contains(alias):
                    selected = animation_name
                    break
            if selected != "":
                break
    if selected != "":
        if current_animation_name != selected:
            animation_player.play(selected, 0.18)
            current_animation_name = selected
        animation_player.speed_scale = 1.0 if requested_name.to_lower() == "idle" else 0.95

func _build_interaction_area() -> void:
    # The player's existing interaction ray queries layer 4 (bit value 8).
    # A separate, small Area3D makes civilians targetable without changing
    # their physical body collision or blocking pedestrian movement.
    var interaction_area := Area3D.new()
    interaction_area.name = "CivilianInteraction"
    interaction_area.collision_layer = 8
    interaction_area.collision_mask = 0
    interaction_area.monitoring = false
    interaction_area.monitorable = true
    var interaction_shape := CollisionShape3D.new()
    var interaction_sphere := SphereShape3D.new()
    interaction_sphere.radius = 0.92
    interaction_shape.shape = interaction_sphere
    interaction_shape.position = Vector3(0.0, 1.0, 0.0)
    interaction_area.add_child(interaction_shape)
    add_child(interaction_area)


func interact(player: Node3D) -> void:
    if player == null or not is_instance_valid(player):
        return
    if global_position.distance_to(player.global_position) > 4.8:
        return
    var direction := player.global_position - global_position
    direction.y = 0.0
    if direction.length_squared() > 0.04:
        look_at(global_position + direction.normalized(), Vector3.UP)
    var message := _player_dialogue_for_occupation()
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state != null:
        mission_state.call("record_interaction", "citizen:" + citizen_name)
        var dialogue_signal: Signal = mission_state.get("dialogue_requested")
        dialogue_signal.emit(citizen_name, message)
    set_meta("last_player_interaction", message)
    set_meta("player_interaction_count", int(get_meta("player_interaction_count", 0)) + 1)


func _player_dialogue_for_occupation() -> String:
    var role := occupation.to_lower()
    if role.contains("nurse") or role.contains("doctor") or role.contains("medical"):
        return "I work at the Mwangaza health facilities. The reception desk can direct you to the right department."
    if role.contains("teacher") or role.contains("lecturer") or role.contains("student"):
        return "The education district is nearby. Ask at the administration office for course and school information."
    if role.contains("vendor") or role.contains("trader") or role.contains("shop"):
        return "Karibu! Have a look around the market. Local traders and shops are open during the day."
    if role.contains("mechanic") or role.contains("engineer") or role.contains("construction"):
        return "I am on shift. The City Motor Works and construction offices handle repairs and site enquiries."
    if role.contains("police") or role.contains("security") or role.contains("guard"):
        return "Please keep public access areas clear. The nearest public service desk can help with enquiries."
    if role.contains("airport") or role.contains("pilot") or role.contains("cabin"):
        return "Airport information and passenger services are available inside the terminal."
    if role.contains("driver") or role.contains("taxi") or role.contains("delivery"):
        return "You can find local transport at the bus terminal. Please use the marked pedestrian crossings."
    if role.contains("farmer") or role.contains("agricultural"):
        return "The rural belt is beyond the city edge. Local farms and the co-operative serve nearby settlements."
    return "Welcome to Mwangaza City. If you need directions, check the city map for nearby public facilities."


func _build_name_tag() -> void:
    name_tag = Label3D.new()
    name_tag.name = "CitizenNameTag"
    name_tag.text = citizen_name + "\n" + occupation
    name_tag.position = Vector3(0.0, 2.05, 0.0)
    name_tag.font_size = 30
    name_tag.pixel_size = 0.0032
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    name_tag.modulate = Color(0.96, 0.97, 1.0, 0.96)
    name_tag.outline_size = 7
    name_tag.outline_modulate = Color(0.025, 0.035, 0.045, 0.96)
    name_tag.visible = false
    body_visual.add_child(name_tag)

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
        if not other.visible or other.speech_bubble == null:
            continue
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
        if speech_bubble != null and is_instance_valid(speech_bubble):
            speech_bubble.visible = false
        return false
    if global_position.distance_to(conversation_partner.global_position) > 5.0:
        conversation_partner.conversation_partner = null
        if conversation_partner.speech_bubble != null and is_instance_valid(conversation_partner.speech_bubble):
            conversation_partner.speech_bubble.visible = false
        conversation_partner = null
        if speech_bubble != null and is_instance_valid(speech_bubble):
            speech_bubble.visible = false
        return false
    if speech_bubble == null or not is_instance_valid(speech_bubble):
        conversation_partner.conversation_partner = null
        conversation_partner = null
        return false
    conversation_timer -= delta
    speech_phase += delta
    var other_position := conversation_partner.global_position
    look_at(Vector3(other_position.x, global_position.y, other_position.z), Vector3.UP)
    # Citizens take turns speaking; the floating subtitle is visible only during a line.
    var speaking := fposmod(speech_phase, 3.2) < 1.65
    speech_bubble.visible = speaking
    if speaking:
        var lines := [
            "Morning, boss. Are you new around here?",
            "I just arrived. I am looking for a room.",
            "Try Sunrise Guest House near the market.",
            "Thank you. I will check it out.",
            "I am heading to the hospital for my shift.",
            "Traffic is heavy near the central roundabout.",
            "The matatu stage is beside the bus terminal.",
            "Do you know where I can find honest work?",
            "Ask at the motor works. They need extra hands.",
            "Fresh vegetables! Good prices this morning.",
            "Please clear the entrance. An ambulance is coming.",
            "Your appointment is at ten. Please be on time.",
            "The power went off in our block last night.",
            "The new apartment tower is almost ready.",
            "That taxi is blocking the pedestrian crossing.",
            "Welcome to Mwangaza. Watch the roads.",
            "Have you seen the police patrol today?",
            "I finish my shift at six this evening.",
            "Can you help me carry these boxes?",
            "Sure. Let us put them beside the shop.",
            "Rent is due at the end of the week.",
            "I am saving up for my own car.",
            "School closes early today.",
            "See you tomorrow. Take care."
        ]
        var voice_index := int(abs(hash(citizen_name)) + int(speech_phase * 0.5)) % lines.size()
        speech_bubble.text = lines[voice_index]
        if voice_player != null and not voice_player.playing:
            var voice_path := "res://assets/audio/npc_line_%02d.wav" % voice_index
            if ResourceLoader.exists(voice_path):
                voice_player.stream = load(voice_path)
                voice_player.pitch_scale = randf_range(0.96, 1.04)
                voice_player.play()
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
