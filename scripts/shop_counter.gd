extends Area3D
class_name ShopCounter
## Simple offline shop interaction point for entering a store and browsing its counter.

@export var shop_name: String = "Mwangaza Shop"

func interact(_player: Node3D) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    var signal_value: Signal = mission_state.get("dialogue_requested")
    signal_value.emit(shop_name, "Welcome. The shop is open for browsing. More stock, purchases and inventory can be connected to the game's economy system.")
