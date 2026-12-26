extends Node
class_name CrowdPerformanceManager
## Centralised crowd activation avoids running hundreds of idle CharacterBody3D
## scripts every physics frame. Only nearby civilians retain physics and rig updates.

const UPDATE_INTERVAL := 0.5
const ACTIVE_RADIUS := 65.0
const VISIBLE_RADIUS := 140.0

var update_clock: float = 0.0
var player: Node3D
var active_count: int = 0
var visible_count: int = 0

func _ready() -> void:
    add_to_group("crowd_performance_managers")
    player = get_tree().get_first_node_in_group("player") as Node3D
    _refresh_crowd()

func _process(delta: float) -> void:
    update_clock += delta
    if update_clock < UPDATE_INTERVAL:
        return
    update_clock = 0.0
    if player == null or not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player") as Node3D
    _refresh_crowd()

func _refresh_crowd() -> void:
    active_count = 0
    visible_count = 0
    if player == null:
        return
    for actor in get_tree().get_nodes_in_group("ambient_citizens"):
        if not actor is AmbientCitizen:
            continue
        var citizen := actor as AmbientCitizen
        var distance := player.global_position.distance_to(citizen.global_position)
        citizen.set_crowd_lod(distance)
        if distance <= ACTIVE_RADIUS:
            active_count += 1
        if distance <= VISIBLE_RADIUS:
            visible_count += 1
    set_meta("active_citizens", active_count)
    set_meta("visible_citizens", visible_count)
