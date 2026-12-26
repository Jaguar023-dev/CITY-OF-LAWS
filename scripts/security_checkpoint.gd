extends Area3D
class_name SecurityCheckpoint
## Player-interactable, timed swing gate with a physical collision barrier.

@export var gate_pivot: Node3D
@export var open_angle_degrees: float = 88.0
@export var auto_close_seconds: float = 8.0
var is_open: bool = false
var interaction_count: int = 0
var _close_timer: Timer

func _ready() -> void:
    _close_timer = Timer.new()
    _close_timer.one_shot = true
    _close_timer.wait_time = auto_close_seconds
    _close_timer.timeout.connect(_on_auto_close_timeout)
    add_child(_close_timer)

func interact(player: Node3D) -> void:
    if player == null or not is_instance_valid(player) or gate_pivot == null or not is_instance_valid(gate_pivot):
        return
    if player.global_position.distance_to(global_position) > 5.0:
        return
    interaction_count += 1
    _set_gate_open(true)
    _close_timer.start(auto_close_seconds)
    var mission_state := get_node_or_null("/root/MissionState")
    if mission_state != null:
        mission_state.call("record_interaction", "security_checkpoint:defence_campus")
        var dialogue_signal: Signal = mission_state.get("dialogue_requested")
        dialogue_signal.emit("Defence Forces Checkpoint", "Checkpoint logged. The controlled gate is opening for a short visitor access window.")

func _on_auto_close_timeout() -> void:
    if is_open:
        _set_gate_open(false)

func _set_gate_open(value: bool) -> void:
    is_open = value
    if gate_pivot == null or not is_instance_valid(gate_pivot):
        return
    var target_angle := deg_to_rad(open_angle_degrees) if value else 0.0
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_SINE)
    tween.set_ease(Tween.EASE_IN_OUT)
    tween.tween_property(gate_pivot, "rotation:y", target_angle, 0.75)
