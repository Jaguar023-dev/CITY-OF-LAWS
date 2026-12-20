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

func _ready() -> void:
    add_to_group("player")
    _build_jaguar_placeholder()
    var saved := SaveManager.load_game()
    if not saved.is_empty():
        var position_data: Dictionary = saved.get("player_position", {})
        if position_data.size() == 3:
            global_position = Vector3(float(position_data.x), float(position_data.y), float(position_data.z))
        SaveManager.apply_saved_mission(saved)
    if not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_jaguar_placeholder() -> void:
    var old_visual := get_node_or_null("Visual")
    if old_visual is MeshInstance3D:
        old_visual.visible = false

    var skin := _make_material(Color(0.34, 0.20, 0.13))
    var shirt := _make_material(Color(0.12, 0.20, 0.25))
    var trousers := _make_material(Color(0.10, 0.12, 0.15))
    var shoes := _make_material(Color(0.035, 0.04, 0.045))
    var hair := _make_material(Color(0.045, 0.035, 0.03))

    _add_capsule_part("JaguarTorso", Vector3(0.0, 0.12, 0.0), 0.30, 0.82, shirt)
    _add_sphere_part("JaguarHead", Vector3(0.0, 0.88, 0.0), 0.22, skin)
    _add_sphere_part("JaguarHair", Vector3(0.0, 1.02, -0.015), 0.205, hair)
    _add_capsule_part("JaguarLeftArm", Vector3(-0.36, 0.13, 0.0), 0.105, 0.70, shirt)
    _add_capsule_part("JaguarRightArm", Vector3(0.36, 0.13, 0.0), 0.105, 0.70, shirt)
    _add_capsule_part("JaguarLeftLeg", Vector3(-0.15, -0.55, 0.0), 0.135, 0.72, trousers)
    _add_capsule_part("JaguarRightLeg", Vector3(0.15, -0.55, 0.0), 0.135, 0.72, trousers)
    _add_box_part("JaguarLeftShoe", Vector3(-0.15, -0.91, -0.055), Vector3(0.25, 0.13, 0.38), shoes)
    _add_box_part("JaguarRightShoe", Vector3(0.15, -0.91, -0.055), Vector3(0.25, 0.13, 0.38), shoes)

func _add_capsule_part(part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = part_position
    part.material_override = material
    add_child(part)

func _add_sphere_part(part_name: String, part_position: Vector3, radius: float, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    part.position = part_position
    part.material_override = material
    add_child(part)

func _add_box_part(part_name: String, part_position: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = part_position
    part.material_override = material
    add_child(part)

func _make_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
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
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()
    var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed

    if direction.length_squared() > 0.001:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, walk_speed * 7.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, walk_speed * 7.0 * delta)

    move_and_slide()

    if Input.is_action_just_pressed("interact"):
        _try_interact()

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
