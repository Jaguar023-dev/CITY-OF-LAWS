extends CharacterBody3D
class_name JaguarController

const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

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
var jaguar_model_path: String = ""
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
    collision_mask = collision_mask | 2 | 4
    _build_jaguar_character()
    var save_manager: Node = get_node_or_null("/root/SaveManager")
    var saved: Dictionary = save_manager.call("load_game") if save_manager != null else {}
    if not saved.is_empty():
        var position_data: Dictionary = saved.get("player_position", {})
        if position_data.size() == 3:
            global_position = Vector3(float(position_data.x), float(position_data.y), float(position_data.z))
        if save_manager != null:
            save_manager.call("apply_saved_mission", saved)
    camera.near = 0.08
    camera.far = 1800.0
    if DisplayServer.is_touchscreen_available():
        var touch_layer := CanvasLayer.new()
        touch_layer.name = "MobileTouchLayer"
        touch_layer.layer = 20
        add_child(touch_layer)
        var touch_controls := Control.new()
        touch_controls.set_script(load("res://scripts/mobile_touch_controls.gd"))
        touch_layer.add_child(touch_controls)
        set_meta("mobile_touch_controls", touch_controls)
    else:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_jaguar_character() -> void:
    var old_visual := get_node_or_null("Visual")
    if old_visual is MeshInstance3D:
        old_visual.visible = false
    # Prefer the project's dedicated Jaguar avatar; use sourced rigged humans as fallbacks.
    var model_candidates: Array[String] = [
        "res://assets/characters/jaguar.glb",
        "res://assets/external/people/casual-man.glb",
        "res://assets/external/people/casual-walker-lod0.glb"
    ]
    var packed: PackedScene = null
    for candidate_path in model_candidates:
        if ResourceLoader.exists(candidate_path):
            packed = load(candidate_path) as PackedScene
            if packed != null:
                jaguar_model_path = candidate_path
                break
    if packed == null:
        push_error("No licensed rigged human model is available for Jaguar.")
        return
    character_root = Node3D.new()
    character_root.name = "JaguarCharacter"
    # CharacterBody origin is at capsule centre; offset the visual to the capsule soles.
    character_root.position.y = -0.9
    add_child(character_root)
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("Jaguar model root is not Node3D.")
        return
    model.name = "JaguarRiggedHuman"
    model.rotation.y = PI
    character_root.add_child(model)
    _fit_humanoid_to_ground(model, 1.78)
    set_meta("jaguar_model_path", jaguar_model_path)
    authored_animation_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if authored_animation_player == null or authored_animation_player.get_animation_list().is_empty():
        push_warning("Jaguar model has no authored animation clips; movement remains physics-driven.")
    else:
        authored_current_animation = _play_human_animation("idle")
    var footstep_audio := AudioStreamPlayer3D.new()
    footstep_audio.name = "FootstepAudio"
    footstep_audio.volume_db = -8.0
    footstep_audio.max_distance = 20.0
    var footstep_path := "res://assets/audio/footstep_concrete.wav"
    if ResourceLoader.exists(footstep_path):
        footstep_audio.stream = load(footstep_path)
    add_child(footstep_audio)
    set_meta("footstep_audio", footstep_audio)
    set_meta("footstep_clock", 0.0)

func _fit_humanoid_to_ground(model: Node3D, target_height: float) -> void:
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y <= 0.01:
        push_error("Could not measure Jaguar model bounds; refusing an ungrounded spawn.")
        return
    var factor := target_height / bounds.size.y
    model.scale *= factor
    model.position.y -= bounds.position.y * factor

func _find_human_animation(kind: String) -> String:
    if authored_animation_player == null:
        return ""
    var aliases: Array[String] = []
    match kind.to_lower():
        "idle":
            aliases = ["idle", "breath", "stand", "rest"]
        "walk":
            aliases = ["walk", "walking", "locomotion"]
        "run":
            aliases = ["run", "sprint", "jog"]
        "jump":
            aliases = ["jump", "fall"]
        _:
            aliases = [kind.to_lower()]
    var names := authored_animation_player.get_animation_list()
    for alias in aliases:
        for animation_name in names:
            if animation_name.to_lower() == alias:
                return animation_name
    for alias in aliases:
        for animation_name in names:
            if animation_name.to_lower().contains(alias):
                return animation_name
    return ""

func _play_human_animation(kind: String) -> String:
    var animation_name := _find_human_animation(kind)
    if animation_name == "":
        return ""
    authored_animation_player.play(animation_name, 0.2)
    return animation_name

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
        var save_manager: Node = get_node_or_null("/root/SaveManager")
        if save_manager != null:
            save_manager.call("save_game", self)
    elif event is InputEventMouseButton and event.pressed and not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative, mouse_sensitivity)
    elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
        _look(event.relative, 0.005)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        _fire_equipped_weapon()
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_R:
            _reload_equipped_weapon()
        elif event.keycode == KEY_1:
            _equip_weapon("sidearm")
        elif event.keycode == KEY_2:
            _equip_weapon("carbine")
        elif event.keycode == KEY_3:
            _equip_weapon("baton")

func _combat_is_available() -> bool:
    return get_meta("driving_vehicle", null) == null and not bool(get_meta("inside_aircraft", false))

func _fire_equipped_weapon() -> void:
    if not _combat_is_available() or camera == null:
        return
    var gameplay := get_node_or_null("/root/Batch10Gameplay")
    if gameplay == null or not gameplay.has_method("fire_weapon"):
        return
    var result: Dictionary = gameplay.call("fire_weapon", camera.global_position, -camera.global_basis.z)
    set_meta("combat_feedback", str(result.get("message", "Target hit." if bool(result.get("hit", false)) else "No target hit.")))

func _reload_equipped_weapon() -> void:
    if not _combat_is_available():
        return
    var gameplay := get_node_or_null("/root/Batch10Gameplay")
    if gameplay != null and gameplay.has_method("reload_weapon"):
        var success := bool(gameplay.call("reload_weapon"))
        set_meta("combat_feedback", "Weapon reloaded." if success else "No reserve ammunition.")

func _equip_weapon(weapon_id: String) -> void:
    if not _combat_is_available():
        return
    var gameplay := get_node_or_null("/root/Batch10Gameplay")
    if gameplay != null and gameplay.has_method("equip_weapon"):
        var success := bool(gameplay.call("equip_weapon", weapon_id))
        set_meta("combat_feedback", "Equipped " + weapon_id + "." if success else "Weapon not owned.")

func _look(delta: Vector2, sensitivity: float) -> void:
    rotate_y(-delta.x * sensitivity)
    look_pitch = clampf(look_pitch - delta.y * sensitivity, deg_to_rad(-35.0), deg_to_rad(55.0))
    camera_pivot.rotation.x = look_pitch

func _update_camera_collision() -> void:
    if camera == null or camera_pivot == null or not is_inside_tree():
        return
    # Rebuild the authored boom every frame so collision never accumulates a
    # shortened local offset after the player leaves a wall or doorway.
    camera.position = Vector3(0.0, 2.4, 5.4)
    camera_pivot.force_update_transform()
    camera.force_update_transform()
    var origin: Vector3 = camera_pivot.global_position
    var desired: Vector3 = camera.global_position
    var boom: Vector3 = desired - origin
    var boom_length: float = boom.length()
    if boom_length < 0.25:
        return

    # A single centre ray misses geometry crossing the camera near plane.
    # Cast a five-ray fan (centre plus four near-plane corners). This avoids
    # shape-cast start-overlap failures at floors/ceilings and allocates no
    # temporary Shape3D/RID resources every frame.
    var camera_basis: Basis = camera.global_transform.basis.orthonormalized()
    var right: Vector3 = camera_basis.x * 0.18
    var up: Vector3 = camera_basis.y * 0.18
    var offsets: Array[Vector3] = [
        Vector3.ZERO,
        right,
        -right,
        up,
        -up
    ]
    var safe_fraction: float = 1.0
    var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
    for offset: Vector3 in offsets:
        var ray_end: Vector3 = desired + offset
        var query := PhysicsRayQueryParameters3D.create(origin, ray_end)
        query.collision_mask = 1
        query.collide_with_areas = false
        query.collide_with_bodies = true
        query.exclude = [get_rid()]
        var hit: Dictionary = space.intersect_ray(query)
        if not hit.is_empty():
            var hit_position: Vector3 = hit.get("position", origin)
            var ray_length: float = origin.distance_to(ray_end)
            if ray_length > 0.001:
                var hit_fraction: float = origin.distance_to(hit_position) / ray_length
                safe_fraction = minf(safe_fraction, hit_fraction - (0.16 / boom_length))

    safe_fraction = clampf(safe_fraction, 0.0, 1.0)
    var safe_position: Vector3 = origin + boom * safe_fraction
    # The player origin is at the feet. Keep the camera above the ground even
    # when the user pitches the view steeply down; the previous -0.25 margin
    # allowed the camera to cross the floor plane.
    safe_position.y = maxf(safe_position.y, global_position.y + 0.35)
    camera.global_position = safe_position
    camera.force_update_transform()

    set_meta("camera_collision_fraction", safe_fraction)
    set_meta("camera_clearance_radius", 0.18)
    set_meta("camera_collision_rays", offsets.size())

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
    var direction := (global_transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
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
    _update_camera_collision()

    # Remove tiny residual vertical velocity after landing to avoid floor jitter.
    if is_on_floor() and velocity.y < 0.0:
        velocity.y = 0.0

    var walking_now := Vector2(velocity.x, velocity.z).length() > 0.45 and is_on_floor()
    _animate_character(delta, walking_now)
    _update_footsteps(delta, walking_now)

    if Input.is_action_just_pressed("interact"):
        _try_interact()

func _animate_character(delta: float, moving: bool) -> void:
    if authored_animation_player != null:
        var desired_kind := "idle"
        if not is_on_floor():
            desired_kind = "jump"
        elif moving:
            desired_kind = "run" if Input.is_action_pressed("sprint") else "walk"
        var desired_animation := _find_human_animation(desired_kind)
        # Use authored walk animation during sprint if this rig has no run clip.
        if desired_animation == "" and desired_kind == "run":
            desired_animation = _find_human_animation("walk")
        if desired_animation == "" and desired_kind == "jump":
            desired_animation = _find_human_animation("idle")
        if desired_animation != "":
            if authored_current_animation != desired_animation:
                authored_animation_player.play(desired_animation, 0.18)
                authored_current_animation = desired_animation
            authored_animation_player.speed_scale = 1.18 if desired_kind == "run" else (0.92 if desired_kind == "walk" else 1.0)
        return

func _update_footsteps(delta: float, walking_now: bool) -> void:
    var player := get_meta("footstep_audio", null) as AudioStreamPlayer3D
    if player == null or player.stream == null:
        return
    var clock := float(get_meta("footstep_clock", 0.0))
    if walking_now:
        clock += delta
        var interval := 0.34 if Input.is_action_pressed("sprint") else 0.48
        if clock >= interval and not player.playing:
            player.pitch_scale = randf_range(0.94, 1.06)
            player.play()
            clock = 0.0
    else:
        clock = 0.0
    set_meta("footstep_clock", clock)

func _try_interact() -> void:
    # Tests, teleports and door transitions can rotate/move the player between
    # physics frames. Refresh the transform hierarchy before using camera axes.
    force_update_transform()
    camera_pivot.force_update_transform()
    camera.force_update_transform()
    # Start at chest height rather than the offset third-person camera. The
    # camera sits behind the player, so casting from it made nearby doors fall
    # outside the old 3.5 m ray and placed the ray above most door panels.
    var from := global_position + Vector3(0.0, 1.0, 0.0)
    var camera_forward := -camera.global_basis.z.normalized()
    if _interact_along(from, camera_forward):
        return
    # Third-person camera pitch/offset can put a nearby doorway just outside
    # the reticle ray. A short level ray along Jaguar's facing direction keeps
    # doors usable on touch devices and after scripted teleports.
    var facing_forward := -global_basis.z
    facing_forward.y = 0.0
    facing_forward = facing_forward.normalized()
    if facing_forward.length_squared() > 0.5:
        _interact_along(from, facing_forward)

func _interact_along(from: Vector3, direction: Vector3) -> bool:
    var query := PhysicsRayQueryParameters3D.create(from, from + direction * 4.5)
    # Interactions use layer 4 (bit value 8); ignore road, ramp and facade
    # collision so scenery cannot block the actual door/counter target.
    query.collision_mask = 8
    query.collide_with_areas = true
    query.collide_with_bodies = true
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return false
    var target: Object = hit.get("collider")
    if target != null and target.has_method("interact"):
        target.interact(self)
        return true
    return false
