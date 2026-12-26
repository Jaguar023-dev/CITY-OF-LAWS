extends Area3D
class_name BuildingPortal
## Ray-interactable door that switches between the exterior shell and a lightweight interior.

var exterior_model: Node3D
var perimeter_collision: StaticBody3D
var interior_root: Node3D
var door_leaf: Node3D
var inside_position: Vector3 = Vector3.ZERO
var outside_position: Vector3 = Vector3.ZERO
var building_label: String = "Building"
var is_inside: bool = false
var interior_builder: Callable

func configure(exterior: Node3D, perimeter: StaticBody3D, interior: Node3D, inside_pos: Vector3, outside_pos: Vector3, door: Node3D, label: String, builder: Callable = Callable()) -> void:
    exterior_model = exterior
    perimeter_collision = perimeter
    interior_root = interior
    inside_position = inside_pos
    outside_position = outside_pos
    door_leaf = door
    building_label = label
    interior_builder = builder

func interact(player: Node3D) -> void:
    if player == null or not is_instance_valid(player):
        return
    if not is_inside and interior_root == null and interior_builder.is_valid():
        interior_root = interior_builder.call() as Node3D
    if interior_root == null:
        return
    var host := get_parent() as Node3D
    if host == null:
        return
    is_inside = not is_inside
    if is_inside:
        exterior_model.visible = false
        perimeter_collision.collision_layer = 0
        perimeter_collision.collision_mask = 0
        interior_root.visible = true
        _set_interior_collision(true)
        player.global_position = host.to_global(inside_position)
        player.rotation.y = 0.0
        player.set_meta("inside_building", true)
        player.set_meta("inside_building_name", building_label)
        _notify("You entered " + building_label + ". Use the door and INTERACT to leave.")
        if door_leaf != null:
            door_leaf.rotation.y = -PI * 0.5
    else:
        _set_interior_collision(false)
        interior_root.visible = false
        exterior_model.visible = true
        perimeter_collision.collision_layer = 1
        perimeter_collision.collision_mask = 1
        player.global_position = host.to_global(outside_position)
        player.rotation.y = 0.0
        player.set_meta("inside_building", false)
        player.remove_meta("inside_building_name")
        _notify("You exited " + building_label + ".")
        if door_leaf != null:
            door_leaf.rotation.y = 0.0
    if player is CharacterBody3D:
        (player as CharacterBody3D).velocity = Vector3.ZERO

func _set_interior_collision(enabled: bool) -> void:
    for body_node in interior_root.find_children("*", "StaticBody3D", true, false):
        var body := body_node as StaticBody3D
        body.collision_layer = 1 if enabled else 0
        body.collision_mask = 1 if enabled else 0
    for area_node in interior_root.find_children("*", "Area3D", true, false):
        var area := area_node as Area3D
        area.monitoring = enabled
        area.monitorable = enabled

func _notify(message: String) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state != null:
        var signal_value: Signal = mission_state.get("dialogue_requested")
        signal_value.emit(building_label, message)
