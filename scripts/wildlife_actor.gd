extends CharacterBody3D
class_name MwangazaWildlifeActor

@export var species_id := "goat"
@export var walk_speed := 0.55
@export var wander_radius := 7.0

var home_position := Vector3.ZERO
var destination := Vector3.ZERO
var idle_left := 0.0
var active_near_player := false
var rng := RandomNumberGenerator.new()
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
    add_to_group("wildlife_actors")
    collision_layer = 4
    collision_mask = 1
    floor_snap_length = 0.2
    safe_margin = 0.04
    var collision := CollisionShape3D.new()
    collision.name = "WildlifeCollision"
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.22 if species_id == "chicken" else (0.42 if species_id == "cow" else 0.30)
    capsule.height = 0.62 if species_id == "chicken" else (1.45 if species_id == "cow" else 1.05)
    collision.shape = capsule
    collision.position.y = capsule.height * 0.5
    add_child(collision)
    home_position = global_position
    destination = home_position
    rng.seed = abs(hash(name)) + 20261226
    idle_left = rng.randf_range(2.0, 6.0)

func _physics_process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var distance := global_position.distance_to(player.global_position)
    active_near_player = distance < 55.0
    if not active_near_player:
        velocity = Vector3.ZERO
        return
    if distance < 5.0:
        var away := global_position - player.global_position
        away.y = 0.0
        if away.length_squared() > 0.01:
            destination = global_position + away.normalized() * (wander_radius * 0.75)
            idle_left = 0.0
    idle_left = maxf(0.0, idle_left - delta)
    if idle_left > 0.0:
        velocity.x = move_toward(velocity.x, 0.0, 3.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 3.0 * delta)
    else:
        var offset := destination - global_position
        offset.y = 0.0
        if offset.length() < 0.75:
            _choose_destination()
            idle_left = rng.randf_range(1.5, 5.5)
        else:
            var direction := offset.normalized()
            velocity.x = move_toward(velocity.x, direction.x * walk_speed, 2.0 * delta)
            velocity.z = move_toward(velocity.z, direction.z * walk_speed, 2.0 * delta)
            look_at(global_position + direction, Vector3.UP)
    if is_on_floor():
        velocity.y = 0.0
    else:
        velocity.y -= gravity * delta
    move_and_slide()
    if get_slide_collision_count() > 0:
        _choose_destination()

func _choose_destination() -> void:
    var angle := rng.randf_range(0.0, TAU)
    var radius := rng.randf_range(1.5, wander_radius)
    destination = home_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
