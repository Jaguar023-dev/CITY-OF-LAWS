extends Area3D
class_name ShopCounter
## Offline shop counter interaction with a persistent interaction record.

@export var shop_name: String = "Mwangaza Shop"
var interaction_count: int = 0
var last_interaction_message: String = ""

func interact(_player: Node3D) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    last_interaction_message = "Welcome! Have a look around. Let me know if you need help finding anything."
    interaction_count += 1
    mission_state.call("record_interaction", "shop:" + shop_name)
    var signal_value: Signal = mission_state.get("dialogue_requested")
    signal_value.emit(shop_name, last_interaction_message)
