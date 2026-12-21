extends CharacterBody3D
class_name JaguarController

@export var walk_speed: float = 5.2
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_pitch: float = 0.0
var character_root: Node3D
var authored_animation_player: AnimationPlayer
var authored_current_animation: String = ""
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var walk_clock: float = 0.0
var coyote_time_left: float = 0.0
var jump_buffer_left: float = 0.0

@export var ground_acceleration: float = 24.0
@export var air_acceleration: float = 8.0
@export var ground_deceleration: float = 30.0
@export var max_fall_speed: float = 38.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

func _ready() -> void:
    add_to_group("player")
    # CharacterBody3D movement is resolved by the physics engine, not frame-position changes.
    floor_snap_length = 0.28
    floor_max_angle = deg_to_rad(48.0)
    floor_stop_on_slope = true
    floor_constant_speed = true
    safe_margin = 0.04
    max_slides = 6
    # Traffic bodies use collision layer 2; keep the player able to collide with them.
    collision_mask = collision_mask | 2
    _build_jaguar_character()
    var saved := SaveManager.load_game()
    if not saved.is_empty():
        var position_data: Dictionary = saved.get("player_position", {})
        if position_data.size() == 3:
            global_position = Vector3(float(position_data.x), float(position_data.y), float(position_data.z))
        SaveManager.apply_saved_mission(saved)
    if not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_jaguar_character() -> void:
    # Hide the placeholder capsule from main.tscn before attaching the imported
    # human model. This prevents the primitive from remaining visible around
    # Jaguar and making the character look like a stick figure.
    var old_visual := get_node_or_null("Visual")
    if old_visual is MeshInstance3D:
        old_visual.visible = false
    # Use the licensed rigged human pack as Jaguar's base mesh. The existing
    # custom GLB remains a last-resort development fallback if the pack is absent.
    var human_path := "res://assets/external/people/casual-man.glb"
    if ResourceLoader.exists(human_path):
        var human_scene := load(human_path) as PackedScene
        if human_scene != null:
            character_root = Node3D.new()
            character_root.name = "JaguarCharacter"
            add_child(character_root)
            var human_model := human_scene.instantiate() as Node3D
            if human_model != null:
                human_model.name = "JaguarRiggedHuman"
                human_model.rotation.y = PI
                character_root.add_child(human_model)
                authored_animation_player = human_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
                if authored_animation_player != null:
                    authored_current_animation = _play_human_animation("idle")
                else:
                    push_error("Jaguar's imported human model has no AnimationPlayer.")
                return
            character_root.queue_free()
            character_root = null
    # Keep the existing authored Jaguar model only as a compatibility fallback.
    var glb_path := "res://assets/characters/jaguar.glb"
    if ResourceLoader.exists(glb_path):
        var character_scene: PackedScene = load(glb_path)
        if character_scene != null:
            character_root = Node3D.new()
            character_root.name = "JaguarCharacter"
            character_root.position.y = -0.9
            add_child(character_root)
            var authored_model := character_scene.instantiate()
            authored_model.name = "JaguarAuthoredFallback"
            character_root.add_child(authored_model)
            authored_animation_player = authored_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
            if authored_animation_player != null and authored_animation_player.has_animation("Idle_Breathing"):
                authored_animation_player.play("Idle_Breathing")
                authored_current_animation = "Idle_Breathing"
            return
    push_error("No rigged human model or authored Jaguar model could be loaded.")

func _play_human_animation(kind: String) -> String:
    if authored_animation_player == null:
        return ""
    for animation_name in authored_animation_player.get_animation_list():
        var lowered := animation_name.to_lower()
        if lowered.contains(kind):
            authored_animation_player.play(animation_name)
            return animation_name
    push_warning("Jaguar animation not found for state: " + kind)
    return ""

    var old_visual := get_node_or_null("Visual")
    if old_visual is MeshInstance3D:
        old_visual.visible = false

    character_root = Node3D.new()
    character_root.name = "JaguarCharacter"
    character_root.position.y = -0.9
    add_child(character_root)

    var skin := _material(Color(0.235, 0.125, 0.078), 0.9)
    var skin_shadow := _material(Color(0.16, 0.078, 0.048), 0.92)
    var lip := _material(Color(0.105, 0.045, 0.038), 0.9)
    var shirt := _material(Color(0.055, 0.19, 0.20), 0.92)
    var shirt_trim := _material(Color(0.025, 0.095, 0.105), 0.9)
    var trousers := _material(Color(0.105, 0.12, 0.13), 0.92)
    var shoes := _material(Color(0.035, 0.04, 0.045), 0.72)
    var hair := _material(Color(0.035, 0.027, 0.023), 0.95)
    var eye_white := _material(Color(0.88, 0.85, 0.78), 0.55)
    var iris := _material(Color(0.10, 0.055, 0.025), 0.45)
    var canvas := _material(Color(0.30, 0.19, 0.11), 0.98)
    var metal := _material(Color(0.42, 0.45, 0.43), 0.35)

    # Feet, trousers and articulated legs.
    _box_part(character_root, "LeftShoe", Vector3(-0.14, 0.075, -0.055), Vector3(0.24, 0.14, 0.38), shoes)
    _box_part(character_root, "RightShoe", Vector3(0.14, 0.075, -0.055), Vector3(0.24, 0.14, 0.38), shoes)
    _box_part(character_root, "LeftSole", Vector3(-0.14, 0.025, -0.055), Vector3(0.245, 0.045, 0.39), hair)
    _box_part(character_root, "RightSole", Vector3(0.14, 0.025, -0.055), Vector3(0.245, 0.045, 0.39), hair)

    left_leg = _limb_pivot("LeftLeg", Vector3(-0.145, 0.91, 0.0), character_root)
    right_leg = _limb_pivot("RightLeg", Vector3(0.145, 0.91, 0.0), character_root)
    _capsule_part(left_leg, "LeftThigh", Vector3(0.0, -0.22, 0.0), 0.125, 0.43, trousers)
    _capsule_part(right_leg, "RightThigh", Vector3(0.0, -0.22, 0.0), 0.125, 0.43, trousers)
    _capsule_part(left_leg, "LeftShin", Vector3(0.0, -0.62, 0.0), 0.095, 0.39, trousers)
    _capsule_part(right_leg, "RightShin", Vector3(0.0, -0.62, 0.0), 0.095, 0.39, trousers)
    _box_part(character_root, "LeftPocket", Vector3(-0.255, 0.66, -0.115), Vector3(0.09, 0.15, 0.025), shirt_trim)
    _box_part(character_root, "RightPocket", Vector3(0.255, 0.66, -0.115), Vector3(0.09, 0.15, 0.025), shirt_trim)

    # Torso, tailored shirt, collar and small clothing details.
    _capsule_part(character_root, "Torso", Vector3(0.0, 1.20, 0.0), 0.285, 0.72, shirt)
    _sphere_part(character_root, "ChestShape", Vector3(0.0, 1.39, -0.035), 0.245, shirt, Vector3(1.18, 0.62, 0.78))
    _sphere_part(character_root, "AbdomenShape", Vector3(0.0, 1.02, -0.015), 0.205, shirt, Vector3(1.02, 0.72, 0.78))
    _box_part(character_root, "ShirtHem", Vector3(0.0, 0.88, 0.0), Vector3(0.47, 0.10, 0.27), shirt_trim)
    _box_part(character_root, "ShirtPlacket", Vector3(0.0, 1.22, -0.268), Vector3(0.045, 0.43, 0.018), shirt_trim)
    _box_part(character_root, "LeftCollar", Vector3(-0.075, 1.52, -0.205), Vector3(0.13, 0.09, 0.07), shirt_trim)
    _box_part(character_root, "RightCollar", Vector3(0.075, 1.52, -0.205), Vector3(0.13, 0.09, 0.07), shirt_trim)
    for button_y in [1.34, 1.21, 1.08]:
        _sphere_part(character_root, "ShirtButton", Vector3(0.0, button_y, -0.285), 0.018, metal)

    # Arms use separate shoulder pivots so a walk cycle can move them.
    left_arm = _limb_pivot("LeftArm", Vector3(-0.34, 1.43, 0.0), character_root)
    right_arm = _limb_pivot("RightArm", Vector3(0.34, 1.43, 0.0), character_root)
    for arm in [left_arm, right_arm]:
        _sphere_part(arm, "Shoulder", Vector3(0.0, -0.015, 0.0), 0.13, shirt, Vector3(1.0, 1.0, 0.95))
        _capsule_part(arm, "UpperArm", Vector3(0.0, -0.20, 0.0), 0.10, 0.39, shirt)
        _capsule_part(arm, "Forearm", Vector3(0.0, -0.48, -0.008), 0.082, 0.31, skin)
        _sphere_part(arm, "Hand", Vector3(0.0, -0.68, -0.015), 0.073, skin, Vector3(0.82, 0.92, 0.62))
        for finger_index in range(4):
            var finger_x := (float(finger_index) - 1.5) * 0.032
            _capsule_part(arm, "Finger", Vector3(finger_x, -0.735, -0.035), 0.014, 0.075, skin)
        _sphere_part(arm, "Thumb", Vector3(-0.065, -0.69, -0.025), 0.025, skin, Vector3(0.8, 1.2, 0.8))
        _capsule_part(arm, "SleeveCuff", Vector3(0.0, -0.36, 0.0), 0.098, 0.22, shirt_trim)
    _box_part(left_arm, "WristWatch", Vector3(0.0, -0.56, -0.07), Vector3(0.07, 0.045, 0.025), metal)

    # Neck and face, with visible eyes, brows, nose and hair silhouette.
    _capsule_part(character_root, "Neck", Vector3(0.0, 1.62, 0.0), 0.085, 0.19, skin)
    _sphere_part(character_root, "Head", Vector3(0.0, 1.79, -0.005), 0.185, skin, Vector3(0.88, 1.15, 0.92))
    _sphere_part(character_root, "Jaw", Vector3(0.0, 1.715, -0.075), 0.125, skin, Vector3(0.92, 0.62, 0.78))
    _sphere_part(character_root, "HairCap", Vector3(0.0, 1.91, 0.015), 0.188, hair, Vector3(0.95, 0.58, 1.0))
    _sphere_part(character_root, "LeftTempleFade", Vector3(-0.155, 1.84, 0.015), 0.055, hair, Vector3(0.55, 1.0, 0.8))
    _sphere_part(character_root, "RightTempleFade", Vector3(0.155, 1.84, 0.015), 0.055, hair, Vector3(0.55, 1.0, 0.8))
    _box_part(character_root, "Hairline", Vector3(0.0, 1.88, -0.17), Vector3(0.27, 0.055, 0.035), hair)
    for eye_x in [-0.067, 0.067]:
        _sphere_part(character_root, "Ear", Vector3(eye_x * 2.5, 1.80, -0.005), 0.052, skin, Vector3(0.65, 1.0, 0.65))
        _sphere_part(character_root, "InnerEar", Vector3(eye_x * 2.5, 1.80, -0.043), 0.025, skin_shadow, Vector3(0.55, 0.85, 0.45))
        _sphere_part(character_root, "EyeWhite", Vector3(eye_x, 1.823, -0.188), 0.024, eye_white, Vector3(1.0, 0.8, 0.5))
        _sphere_part(character_root, "Iris", Vector3(eye_x, 1.823, -0.204), 0.012, iris)
        _box_part(character_root, "Eyebrow", Vector3(eye_x, 1.865, -0.185), Vector3(0.065, 0.014, 0.018), hair)
    _capsule_part(character_root, "NoseBridge", Vector3(0.0, 1.785, -0.18), 0.022, 0.095, skin)
    _sphere_part(character_root, "NoseTip", Vector3(0.0, 1.755, -0.213), 0.032, skin, Vector3(0.9, 0.72, 0.8))
    for nostril_x in [-0.018, 0.018]:
        _sphere_part(character_root, "Nostril", Vector3(nostril_x, 1.742, -0.226), 0.008, skin_shadow, Vector3(1.0, 0.7, 0.5))
    _box_part(character_root, "UpperLip", Vector3(0.0, 1.718, -0.193), Vector3(0.075, 0.014, 0.018), lip)
    _box_part(character_root, "LowerLip", Vector3(0.0, 1.699, -0.19), Vector3(0.062, 0.012, 0.016), skin_shadow)
    _sphere_part(character_root, "LeftCheek", Vector3(-0.095, 1.765, -0.14), 0.052, skin, Vector3(1.0, 0.72, 0.55))
    _sphere_part(character_root, "RightCheek", Vector3(0.095, 1.765, -0.14), 0.052, skin, Vector3(1.0, 0.72, 0.55))

    # The backpack is part of Jaguar's arrival story.
    _box_part(character_root, "Backpack", Vector3(0.0, 1.22, 0.22), Vector3(0.34, 0.43, 0.17), canvas)
    _box_part(character_root, "BackpackTop", Vector3(0.0, 1.48, 0.22), Vector3(0.30, 0.12, 0.18), canvas)
    _box_part(character_root, "BackpackPocket", Vector3(0.0, 1.12, 0.315), Vector3(0.22, 0.15, 0.025), canvas)
    for strap_x in [-0.13, 0.13]:
        _box_part(character_root, "BackpackStrap", Vector3(strap_x, 1.22, -0.12), Vector3(0.055, 0.48, 0.045), canvas)

func _limb_pivot(part_name: String, part_position: Vector3, parent: Node3D) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = part_name
    pivot.position = part_position
    parent.add_child(pivot)
    return pivot

func _capsule_part(parent: Node3D, part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = part_position
    part.material_override = material
    parent.add_child(part)

func _sphere_part(parent: Node3D, part_name: String, part_position: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    part.scale = scale
    part.position = part_position
    part.material_override = material
    parent.add_child(part)

func _box_part(parent: Node3D, part_name: String, part_position: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = part_position
    part.material_override = material
    parent.add_child(part)

func _material(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.keycode == KEY_F5 and event.pressed:
        SaveManager.save_game(self)
    elif event is InputEventMouseButton and event.pressed and not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative, mouse_sensitivity)
    elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
        _look(event.relative, 0.005)

func _look(delta: Vector2, sensitivity: float) -> void:
    rotate_y(-delta.x * sensitivity)
    look_pitch = clampf(look_pitch - delta.y * sensitivity, deg_to_rad(-35.0), deg_to_rad(55.0))
    camera_pivot.rotation.x = look_pitch

func _physics_process(delta: float) -> void:
    # Small jump buffer and coyote window make touch controls forgiving without
    # allowing an airborne second jump.
    if Input.is_action_just_pressed("jump"):
        jump_buffer_left = jump_buffer_time
    else:
        jump_buffer_left = maxf(0.0, jump_buffer_left - delta)

    if is_on_floor():
        coyote_time_left = coyote_time
    else:
        coyote_time_left = maxf(0.0, coyote_time_left - delta)
        velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)

    if jump_buffer_left > 0.0 and coyote_time_left > 0.0:
        velocity.y = jump_velocity
        jump_buffer_left = 0.0
        coyote_time_left = 0.0

    var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
    var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
    var target_x := direction.x * speed
    var target_z := direction.z * speed
    var acceleration := ground_acceleration if is_on_floor() else air_acceleration

    if direction.length_squared() > 0.001:
        velocity.x = move_toward(velocity.x, target_x, acceleration * delta)
        velocity.z = move_toward(velocity.z, target_z, acceleration * delta)
    else:
        var braking := ground_deceleration if is_on_floor() else air_acceleration * 0.5
        velocity.x = move_toward(velocity.x, 0.0, braking * delta)
        velocity.z = move_toward(velocity.z, 0.0, braking * delta)

    move_and_slide()

    # Remove tiny residual vertical velocity after landing to avoid floor jitter.
    if is_on_floor() and velocity.y < 0.0:
        velocity.y = 0.0

    _animate_character(delta, Vector2(velocity.x, velocity.z).length() > 0.45 and is_on_floor())

    if Input.is_action_just_pressed("interact"):
        _try_interact()

func _animate_character(delta: float, moving: bool) -> void:
    if authored_animation_player != null:
        var desired_kind := "idle"
        if moving:
            desired_kind = "run" if Input.is_action_pressed("sprint") else "walk"
        var desired_animation := ""
        if character_root != null and character_root.get_node_or_null("JaguarRiggedHuman") != null:
            for animation_name in authored_animation_player.get_animation_list():
                if animation_name.to_lower().contains(desired_kind):
                    desired_animation = animation_name
                    break
        else:
            desired_animation = "Idle_Breathing" if desired_kind == "idle" else ("Run_Cycle" if desired_kind == "run" else "Walk_Cycle")
        if desired_animation != "" and authored_animation_player.has_animation(desired_animation):
            if authored_current_animation != desired_animation:
                authored_animation_player.play(desired_animation, 0.18)
                authored_current_animation = desired_animation
            authored_animation_player.speed_scale = 1.15 if desired_kind == "run" else 1.0
        return
    if left_leg == null or right_leg == null or left_arm == null or right_arm == null:
        return
    if moving:
        var pace := 11.0 if Input.is_action_pressed("sprint") else 8.0
        walk_clock += delta * pace
        var swing := sin(walk_clock) * 0.48
        left_leg.rotation.x = swing
        right_leg.rotation.x = -swing
        left_arm.rotation.x = -swing * 0.72
        right_arm.rotation.x = swing * 0.72
        character_root.position.y = -0.9 + absf(sin(walk_clock * 2.0)) * 0.025
    else:
        left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, delta * 8.0)
        right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, delta * 8.0)
        left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.0, delta * 8.0)
        right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.0, delta * 8.0)
        character_root.position.y = lerpf(character_root.position.y, -0.9, delta * 8.0)

func _try_interact() -> void:
    var from := camera.global_position
    var to := from + (-camera.global_basis.z * 3.5)
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return
    var target: Object = hit.get("collider")
    if target != null and target.has_method("interact"):
        target.interact(self)
