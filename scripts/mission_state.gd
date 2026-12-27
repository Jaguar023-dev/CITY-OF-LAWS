extends Node

signal objective_changed(new_objective: String)
signal dialogue_requested(speaker: String, line: String)
signal mission_changed(mission_id: String, state: String)
signal economy_changed(balance: int)
signal progression_changed(level: int, experience: int)

const STARTING_CASH := 2500
const XP_PER_LEVEL := 500
const ITEMS := {
    "bottled_water":{"name":"Bottled water","price":35,"description":"Drinking water"},
    "meal_pack":{"name":"Meal pack","price":120,"description":"A packed meal"},
    "basic_outfit":{"name":"Everyday outfit","price":450,"description":"A clean everyday clothing set"}
}
var current_objective := "Explore Mwangaza City and visit the bus terminal."
var mission_started := true
var completed_interactions: Array[String] = []
var missions: Array[Dictionary] = []
var active_mission_id := ""
var cash_balance := STARTING_CASH
var experience := 0
var player_level := 1
var inventory: Dictionary = {}
var owned_vehicle_ids: Array[String] = []
var transaction_history: Array[Dictionary] = []
var completed_mission_ids: Array[String] = []
var _targets: Dictionary = {}
var _check_clock := 0.0

func _ready() -> void:
    _build_missions()
    set_process(true)

func _build_missions() -> void:
    missions.clear()
    _targets.clear()
    var map_data: Dictionary = preload("res://scripts/map_data.gd").build()
    var landmarks: Array = map_data.get("landmarks", [])
    var definitions := [
        ["gov_records_visit","A Matter of Records","Government assignment","Visit the Republic Government Secretariat and check in at public reception.","Republic Government Secretariat",650,180],
        ["market_supply_run","Market Supply Run","Delivery","Travel to Mwangaza Retail Supermarket and collect the supply order.","Mwangaza Retail Supermarket",420,120],
        ["airport_transfer","Airport Connection","Transport","Travel to Mwangaza International Airport Terminal and report to the passenger desk.","Mwangaza International Airport Terminal",800,220],
        ["hospital_community_visit","Community Check-in","Public service","Visit Mwangaza General Hospital Campus and check in with reception.","Mwangaza General Hospital Campus",500,150],
        ["bus_depot_visit","The Daily Commute","Transport","Visit Mwangaza Bus Depot and check the public transport interchange.","Mwangaza Bus Depot",350,100],
        ["sports_park_discovery","City Recreation","Exploration","Discover Mwangaza Sports and Events Park.","Mwangaza Sports and Events Park",300,90]
    ]
    for definition in definitions:
        var target_name := str(definition[4])
        for landmark in landmarks:
            if str(landmark.get("name","")).to_lower() == target_name.to_lower() and landmark.get("position") is Vector3:
                var mission_id := str(definition[0])
                missions.append({
                    "id":mission_id,"name":str(definition[1]),"category":str(definition[2]),
                    "description":str(definition[3]),"starting_location":"Mwangaza Central",
                    "target_id":str(landmark.get("id",target_name)),"target_name":target_name,
                    "objective":"Reach " + target_name,"completion_conditions":["Reach the marked destination"],
                    "failure_conditions":["Abandon the assignment"],"reward":int(definition[5]),
                    "xp":int(definition[6]),"state":"available"
                })
                _targets[mission_id] = landmark.position
                break

func _process(delta: float) -> void:
    _check_clock += delta
    if _check_clock < 0.25:
        return
    _check_clock = 0.0
    if active_mission_id.is_empty():
        return
    var mission := _find_mission(active_mission_id)
    if mission.is_empty() or str(mission.get("state","")) != "active" or not _targets.has(active_mission_id):
        return
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var position := player.global_position
    var vehicle: Variant = player.get_meta("driving_vehicle", null)
    if vehicle is Node3D and is_instance_valid(vehicle):
        position = vehicle.global_position
    var aircraft := get_tree().get_first_node_in_group("player_piloted_aircraft") as Node3D
    if aircraft != null:
        position = aircraft.global_position
    if position.distance_to(_targets[active_mission_id]) <= 12.0:
        _complete_active_mission()

func _find_mission(mission_id: String) -> Dictionary:
    for mission in missions:
        if str(mission.get("id","")) == mission_id:
            return mission
    return {}

func get_mission_catalog() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for mission in missions:
        result.append(mission.duplicate(true))
    return result

func accept_mission(mission_id: String) -> bool:
    if not active_mission_id.is_empty() or not _targets.has(mission_id):
        return false
    var mission := _find_mission(mission_id)
    if mission.is_empty() or str(mission.get("state","")) != "available":
        return false
    mission["state"] = "active"
    active_mission_id = mission_id
    update_objective(str(mission.objective))
    mission_changed.emit(mission_id,"active")
    dialogue_requested.emit(str(mission.name),"Assignment accepted. " + str(mission.description))
    return true

func abandon_mission(mission_id: String = "") -> bool:
    var selected := mission_id if not mission_id.is_empty() else active_mission_id
    var mission := _find_mission(selected)
    if mission.is_empty() or str(mission.get("state","")) != "active":
        return false
    mission["state"] = "abandoned"
    active_mission_id = ""
    update_objective("Explore Mwangaza City or accept another assignment.")
    mission_changed.emit(selected,"abandoned")
    return true

func fail_mission(mission_id: String, reason: String = "Assignment failed.") -> bool:
    var mission := _find_mission(mission_id)
    if mission.is_empty() or str(mission.get("state","")) != "active":
        return false
    mission["state"] = "failed"
    if active_mission_id == mission_id:
        active_mission_id = ""
        update_objective("Assignment failed. Continue exploring the city.")
    mission_changed.emit(mission_id,"failed")
    dialogue_requested.emit(str(mission.name),reason)
    return true

func _complete_active_mission() -> void:
    var mission := _find_mission(active_mission_id)
    if mission.is_empty() or str(mission.get("state","")) != "active":
        return
    var mission_id := active_mission_id
    mission["state"] = "objective_completed"
    mission_changed.emit(mission_id,"objective_completed")
    mission["state"] = "completed"
    if not completed_mission_ids.has(mission_id):
        completed_mission_ids.append(mission_id)
        var reward := int(mission.get("reward",0))
        cash_balance += reward
        _record_transaction("mission_reward",reward,str(mission.get("name",mission_id)))
        grant_experience(int(mission.get("xp",0)))
    active_mission_id = ""
    update_objective("Assignment complete. Choose another mission or explore Mwangaza City.")
    economy_changed.emit(cash_balance)
    mission_changed.emit(mission_id,"completed")
    dialogue_requested.emit(str(mission.name),"Assignment complete. Reward: KSh %d." % int(mission.reward))

func update_objective(value: String) -> void:
    if value == current_objective:
        return
    current_objective = value
    objective_changed.emit(value)

func record_interaction(interaction_id: String) -> void:
    if not interaction_id.is_empty() and not completed_interactions.has(interaction_id):
        completed_interactions.append(interaction_id)

func has_interacted(interaction_id: String) -> bool:
    return completed_interactions.has(interaction_id)

func purchase_item(item_id: String, quantity: int = 1, shop_name: String = "City shop") -> bool:
    if quantity <= 0 or not ITEMS.has(item_id):
        return false
    var item: Dictionary = ITEMS[item_id]
    var total := int(item.price) * quantity
    if cash_balance < total:
        dialogue_requested.emit(shop_name,"Not enough cash. This purchase costs KSh %d." % total)
        return false
    cash_balance -= total
    inventory[item_id] = int(inventory.get(item_id,0)) + quantity
    _record_transaction("purchase",-total,"%s x%d at %s" % [str(item.name),quantity,shop_name])
    economy_changed.emit(cash_balance)
    dialogue_requested.emit(shop_name,"Purchase complete: %s x%d added to inventory. KSh %d remaining." % [str(item.name),quantity,cash_balance])
    return true

func add_item(item_id: String, quantity: int = 1) -> bool:
    if item_id.is_empty() or quantity <= 0:
        return false
    inventory[item_id] = int(inventory.get(item_id,0)) + quantity
    return true

func remove_item(item_id: String, quantity: int = 1) -> bool:
    if quantity <= 0 or int(inventory.get(item_id,0)) < quantity:
        return false
    var remaining := int(inventory[item_id]) - quantity
    if remaining == 0:
        inventory.erase(item_id)
    else:
        inventory[item_id] = remaining
    return true

func grant_experience(amount: int) -> bool:
    if amount <= 0:
        return false
    experience += amount
    var new_level := int(floor(float(experience) / float(XP_PER_LEVEL))) + 1
    if new_level != player_level:
        player_level = new_level
        dialogue_requested.emit("Player progression","Level up! You are now level %d." % player_level)
    progression_changed.emit(player_level,experience)
    return true

func _record_transaction(kind: String, amount: int, description: String) -> void:
    transaction_history.append({"type":kind,"amount":amount,"description":description,"balance":cash_balance})
    if transaction_history.size() > 100:
        transaction_history.pop_front()

func get_gameplay_save_state() -> Dictionary:
    var states: Dictionary = {}
    for mission in missions:
        states[str(mission.id)] = str(mission.get("state","available"))
    return {"cash_balance":cash_balance,"experience":experience,"player_level":player_level,
        "inventory":inventory.duplicate(true),"owned_vehicle_ids":owned_vehicle_ids.duplicate(),
        "transaction_history":transaction_history.duplicate(true),"completed_mission_ids":completed_mission_ids.duplicate(),
        "mission_states":states,"active_mission_id":active_mission_id,"current_objective":current_objective,
        "completed_interactions":completed_interactions.duplicate()}

func restore_gameplay_save_state(data: Dictionary) -> bool:
    if data.is_empty():
        return false
    cash_balance = maxi(0,int(data.get("cash_balance",STARTING_CASH)))
    experience = maxi(0,int(data.get("experience",0)))
    player_level = maxi(1,int(data.get("player_level",int(floor(float(experience)/XP_PER_LEVEL))+1)))
    var saved_inventory: Variant = data.get("inventory",{})
    if saved_inventory is Dictionary:
        inventory.clear()
        for item_id in saved_inventory:
            if int(saved_inventory[item_id]) > 0:
                inventory[str(item_id)] = int(saved_inventory[item_id])
    var vehicles: Variant = data.get("owned_vehicle_ids",[])
    if vehicles is Array:
        owned_vehicle_ids.clear()
        for vehicle_id in vehicles:
            if not owned_vehicle_ids.has(str(vehicle_id)):
                owned_vehicle_ids.append(str(vehicle_id))
    var completed: Variant = data.get("completed_mission_ids",[])
    if completed is Array:
        completed_mission_ids.clear()
        for mission_id in completed:
            if not completed_mission_ids.has(str(mission_id)):
                completed_mission_ids.append(str(mission_id))
    var states: Variant = data.get("mission_states",{})
    if states is Dictionary:
        for mission in missions:
            var state := str(states.get(str(mission.id),"available"))
            if state in ["available","active","objective_completed","completed","failed","abandoned"]:
                mission["state"] = state
    active_mission_id = str(data.get("active_mission_id",""))
    var active := _find_mission(active_mission_id)
    if active_mission_id.is_empty() or active.is_empty() or str(active.get("state","")) != "active":
        active_mission_id = ""
    var history: Variant = data.get("transaction_history",[])
    if history is Array:
        transaction_history.clear()
        for entry in history:
            if entry is Dictionary:
                transaction_history.append(entry.duplicate(true))
    var interactions: Variant = data.get("completed_interactions",[])
    if interactions is Array:
        completed_interactions.clear()
        for entry in interactions:
            completed_interactions.append(str(entry))
    update_objective(str(data.get("current_objective",current_objective)))
    economy_changed.emit(cash_balance)
    progression_changed.emit(player_level,experience)
    return true

func get_player_summary() -> Dictionary:
    return {"cash":cash_balance,"experience":experience,"level":player_level,"inventory_items":inventory.size(),"active_mission":active_mission_id}

func purchase_vehicle(vehicle_id: String, price: int) -> bool:
    if price <= 0 or owned_vehicle_ids.has(vehicle_id):
        return false
    var catalog := preload("res://scripts/vehicle_catalog.gd")
    if not catalog.get_vehicle_ids().has(vehicle_id) or cash_balance < price:
        return false
    cash_balance -= price
    owned_vehicle_ids.append(vehicle_id)
    _record_transaction("vehicle_purchase",-price,"Owned vehicle: " + vehicle_id)
    economy_changed.emit(cash_balance)
    return true

func purchase_aircraft(aircraft_id: String, price: int) -> bool:
    if price <= 0 or cash_balance < price:
        return false
    var catalog := preload("res://scripts/aircraft_catalog.gd")
    if catalog.get_profile(aircraft_id).is_empty():
        return false
    var ownership_id := "aircraft:" + aircraft_id
    if owned_vehicle_ids.has(ownership_id):
        return false
    cash_balance -= price
    owned_vehicle_ids.append(ownership_id)
    _record_transaction("aircraft_purchase",-price,"Owned aircraft: " + aircraft_id)
    economy_changed.emit(cash_balance)
    return true


func charge_player(amount: int, reason: String, transaction_type: String = "service_payment") -> bool:
    if amount <= 0 or cash_balance < amount or reason.strip_edges().is_empty():
        return false
    cash_balance -= amount
    _record_transaction(transaction_type,-amount,reason)
    economy_changed.emit(cash_balance)
    dialogue_requested.emit("Payment","Paid KSh %d. Remaining balance: KSh %d." % [amount,cash_balance])
    return true

func credit_player(amount: int, reason: String, transaction_type: String = "service_income") -> bool:
    if amount <= 0 or reason.strip_edges().is_empty():
        return false
    cash_balance += amount
    _record_transaction(transaction_type,amount,reason)
    economy_changed.emit(cash_balance)
    return true
