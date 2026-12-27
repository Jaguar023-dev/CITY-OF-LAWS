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
    last_interaction_message = "Welcome to %s. Available goods: bottled water KSh 35, meal pack KSh 120, everyday outfit KSh 450. Use the shop purchase service to buy goods; purchases are delivered to your inventory." % shop_name
    interaction_count += 1
    mission_state.call("record_interaction", "shop:" + shop_name)
    var signal_value: Signal = mission_state.get("dialogue_requested")
    signal_value.emit(shop_name, last_interaction_message)

func get_product_catalog() -> Dictionary:
    return {
        "bottled_water":{"name":"Bottled water","price":35},
        "meal_pack":{"name":"Meal pack","price":120},
        "basic_outfit":{"name":"Everyday outfit","price":450}
    }

func purchase_product(item_id: String, quantity: int = 1) -> bool:
    var state := get_node_or_null("/root/MissionState")
    if state == null or not state.has_method("purchase_item"):
        return false
    return bool(state.call("purchase_item", item_id, quantity, shop_name))
