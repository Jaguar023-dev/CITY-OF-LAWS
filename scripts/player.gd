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
    var saved := SaveManager.load_game()
    if not saved.is_empty():
        var position_data: Dictionary = saved.get("player_position", {})
        if position_data.size() == 3:
            global_position = Vector3(float(position_data.x), float(position_data.y), float(position_data.z))
        SaveManager.apply_saved_mission(saved)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.keycode == KEY_F5 and event.pressed:
        SaveManager.save_game(self)
    elif event is InputEventMouseButton and event.pressed:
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
