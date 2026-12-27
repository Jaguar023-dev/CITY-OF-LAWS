extends Node
## Batch 10 persistent gameplay services. All transactions are offline and use MissionState cash.

signal gameplay_changed
signal player_damaged(remaining_health: float, damage: float)
signal combat_hit(target: Node, damage: float)

const VEHICLE_PRICES := {"compact":8500,"sedan":14500,"luxury":42000,"taxi":12000,"suv":26000,"pickup":22000,"sports":58000,"van":18000,"truck":68000,"bus":52000,"police":0,"motorcycle":6500,"scooter":4200}
const AIRCRAFT_PRICES := {"light_trainer":95000,"regional_turboprop":680000,"airliner":2400000,"business_jet":1450000,"cargo":1850000,"utility_twin":210000,"jet_trainer":1250000,"light_helicopter":780000,"rescue_helicopter":2200000,"patrol_twin":520000,"modern_fighter":4800000,"maritime_patrol":3100000,"military_cargo":3600000,"military_transport_helicopter":2900000,"medical_evac":920000,"government_transport":1350000,"tiltrotor_transport":2700000,"single_turboprop":165000}
const WEAPONS := {
    "unarmed":{"name":"Unarmed","damage":8.0,"range":2.2,"magazine":0,"reserve":0,"rate":0.8},
    "baton":{"name":"Training baton","damage":18.0,"range":2.8,"magazine":0,"reserve":0,"rate":0.65},
    "sidearm":{"name":"Service sidearm","damage":24.0,"range":65.0,"magazine":12,"reserve":48,"rate":0.28},
    "carbine":{"name":"Patrol carbine","damage":32.0,"range":105.0,"magazine":24,"reserve":96,"rate":0.16}
}
const BUSINESSES := {
    "grocery":{"name":"Mwangaza Grocery","items":["bottled_water","meal_pack"]},
    "clothing":{"name":"City Clothing House","items":["basic_outfit"]},
    "garage":{"name":"Mwangaza Auto Workshop","services":["repair","recovery"]},
    "fuel":{"name":"Mwangaza Fuel Station","services":["refuel"]},
    "airport":{"name":"Mwangaza Airport Services","services":["flight_training","aircraft_storage"]},
    "restaurant":{"name":"City Restaurant","items":["meal_pack"]},
    "hotel":{"name":"Mwangaza City Hotel","services":["rest"]},
    "dealership":{"name":"City Motor Dealership","services":["vehicle_purchase"]}
}
var vehicle_records: Dictionary = {}
var aircraft_records: Dictionary = {}
var active_vehicle_id := ""
var active_aircraft_id := ""
var player_health := 100.0
var max_player_health := 100.0
var equipped_weapon := "unarmed"
var weapon_ammunition: Dictionary = {"sidearm":0,"carbine":0}
var wanted_level := 0
var event_history: Array[Dictionary] = []
var dialogue_context: Dictionary = {}

func _ready() -> void:
    add_to_group("batch10_gameplay")

func _mission_state() -> Node:
    return get_node_or_null("/root/MissionState")

func get_business_catalog() -> Dictionary:
    return BUSINESSES.duplicate(true)

func purchase_business_item(item_id: String, quantity: int = 1, business_id: String = "grocery") -> bool:
    if not BUSINESSES.has(business_id):
        return false
    var items: Array = BUSINESSES[business_id].get("items", [])
    if not items.has(item_id):
        return false
    var state := _mission_state()
    return state != null and bool(state.call("purchase_item", item_id, quantity, str(BUSINESSES[business_id].name)))

func buy_vehicle(vehicle_id: String) -> bool:
    if not VEHICLE_PRICES.has(vehicle_id) or int(VEHICLE_PRICES[vehicle_id]) <= 0:
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("purchase_vehicle", vehicle_id, int(VEHICLE_PRICES[vehicle_id]))):
        return false
    vehicle_records[vehicle_id] = {"id":vehicle_id,"condition":100.0,"fuel":100.0,"stored":true,"purchased_at":Time.get_unix_time_from_system()}
    if active_vehicle_id.is_empty():
        active_vehicle_id = vehicle_id
    gameplay_changed.emit()
    return true

func buy_aircraft(aircraft_id: String) -> bool:
    if not AIRCRAFT_PRICES.has(aircraft_id) or int(AIRCRAFT_PRICES[aircraft_id]) <= 0:
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("purchase_aircraft", aircraft_id, int(AIRCRAFT_PRICES[aircraft_id]))):
        return false
    aircraft_records[aircraft_id] = {"id":aircraft_id,"condition":100.0,"fuel":100.0,"stored":true,"qualified":aircraft_id == "light_trainer"}
    if active_aircraft_id.is_empty():
        active_aircraft_id = aircraft_id
    gameplay_changed.emit()
    return true

func set_vehicle_stored(vehicle_id: String, stored: bool) -> bool:
    if not vehicle_records.has(vehicle_id):
        return false
    vehicle_records[vehicle_id]["stored"] = stored
    gameplay_changed.emit()
    return true

func set_aircraft_stored(aircraft_id: String, stored: bool) -> bool:
    if not aircraft_records.has(aircraft_id):
        return false
    aircraft_records[aircraft_id]["stored"] = stored
    gameplay_changed.emit()
    return true

func select_owned_vehicle(vehicle_id: String) -> bool:
    if not vehicle_records.has(vehicle_id) or bool(vehicle_records[vehicle_id].get("stored", true)):
        return false
    active_vehicle_id = vehicle_id
    gameplay_changed.emit()
    return true

func select_owned_aircraft(aircraft_id: String) -> bool:
    if not aircraft_records.has(aircraft_id) or bool(aircraft_records[aircraft_id].get("stored", true)):
        return false
    if not bool(aircraft_records[aircraft_id].get("qualified", false)):
        return false
    active_aircraft_id = aircraft_id
    gameplay_changed.emit()
    return true

func service_owned_vehicle(vehicle_id: String, repair_points: float, fuel_points: float) -> bool:
    if not vehicle_records.has(vehicle_id) or repair_points < 0.0 or fuel_points < 0.0:
        return false
    var record: Dictionary = vehicle_records[vehicle_id]
    var repair := minf(repair_points, 100.0 - float(record.get("condition",100.0)))
    var fuel := minf(fuel_points, 100.0 - float(record.get("fuel",100.0)))
    var cost := int(ceil(repair * 22.0 + fuel * 9.0))
    if cost <= 0:
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("charge_player",cost,"Vehicle service: " + vehicle_id,"vehicle_service")):
        return false
    record["condition"] = minf(100.0,float(record.get("condition",100.0)) + repair)
    record["fuel"] = minf(100.0,float(record.get("fuel",100.0)) + fuel)
    vehicle_records[vehicle_id] = record
    gameplay_changed.emit()
    return true

func damage_owned_vehicle(vehicle_id: String, amount: float) -> bool:
    if not vehicle_records.has(vehicle_id) or amount <= 0.0:
        return false
    vehicle_records[vehicle_id]["condition"] = maxf(0.0,float(vehicle_records[vehicle_id].get("condition",100.0)) - amount)
    gameplay_changed.emit()
    return true

func qualify_pilot(aircraft_class: String) -> bool:
    if aircraft_class.strip_edges().is_empty():
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("has_interacted","flight_training_completed")):
        return false
    for aircraft_id in aircraft_records:
        var profile: Dictionary = preload("res://scripts/aircraft_catalog.gd").get_profile(str(aircraft_id))
        if str(profile.get("class","")) == aircraft_class:
            aircraft_records[aircraft_id]["qualified"] = true
    gameplay_changed.emit()
    return true

func heal_player(amount: float) -> bool:
    if amount <= 0.0 or player_health >= max_player_health:
        return false
    player_health = minf(max_player_health,player_health + amount)
    gameplay_changed.emit()
    return true

func apply_player_damage(amount: float, source: String = "world") -> bool:
    if amount <= 0.0 or player_health <= 0.0:
        return false
    player_health = maxf(0.0,player_health - amount)
    if source == "hostile_npc" or source == "weapon":
        wanted_level = mini(5,wanted_level + 1)
    player_damaged.emit(player_health,amount)
    gameplay_changed.emit()
    return true

func purchase_weapon(weapon_id: String, price: int, reserve_ammo: int = 0) -> bool:
    if not WEAPONS.has(weapon_id) or weapon_id in ["unarmed","baton"] or price <= 0 or reserve_ammo < 0:
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("charge_player",price,"Purchase " + str(WEAPONS[weapon_id].name),"weapon_purchase")):
        return false
    if not bool(state.call("add_item",weapon_id,1)):
        state.call("credit_player",price,"Refund failed weapon inventory grant","refund")
        return false
    weapon_ammunition[weapon_id] = int(weapon_ammunition.get(weapon_id,0)) + reserve_ammo
    gameplay_changed.emit()
    return true

func purchase_ammunition(weapon_id: String, rounds: int, price: int) -> bool:
    if not weapon_ammunition.has(weapon_id) or rounds <= 0 or price <= 0 or not _has_weapon_item(weapon_id):
        return false
    var state := _mission_state()
    if state == null or not bool(state.call("charge_player",price,"Ammunition purchase: " + weapon_id,"ammunition_purchase")):
        return false
    weapon_ammunition[weapon_id] = int(weapon_ammunition[weapon_id]) + rounds
    gameplay_changed.emit()
    return true

func equip_weapon(weapon_id: String) -> bool:
    if not WEAPONS.has(weapon_id):
        return false
    if weapon_id in ["sidearm","carbine"] and not _has_weapon_item(weapon_id):
        return false
    equipped_weapon = weapon_id
    gameplay_changed.emit()
    return true

func _has_weapon_item(weapon_id: String) -> bool:
    var state := _mission_state()
    if state == null:
        return false
    var inventory: Dictionary = state.get("inventory")
    return int(inventory.get(weapon_id,0)) > 0

func reload_weapon() -> bool:
    if not WEAPONS.has(equipped_weapon) or not weapon_ammunition.has(equipped_weapon):
        return false
    var spec: Dictionary = WEAPONS[equipped_weapon]
    var reserve := int(weapon_ammunition[equipped_weapon])
    var magazine := int(spec.magazine)
    if reserve <= 0:
        return false
    var loaded := mini(magazine,reserve)
    weapon_ammunition[equipped_weapon] = reserve - loaded
    dialogue_context["loaded_ammo"] = loaded
    gameplay_changed.emit()
    return true

func fire_weapon(origin: Vector3, direction: Vector3) -> Dictionary:
    if not WEAPONS.has(equipped_weapon) or equipped_weapon == "unarmed":
        return {"ok":false,"message":"No weapon is equipped."}
    var spec: Dictionary = WEAPONS[equipped_weapon]
    if equipped_weapon != "baton":
        var ammo := int(dialogue_context.get("loaded_ammo",0))
        if ammo <= 0:
            return {"ok":false,"message":"Reload before firing."}
        dialogue_context["loaded_ammo"] = ammo - 1
    var query := PhysicsRayQueryParameters3D.create(origin,origin + direction.normalized() * float(spec.range))
    query.collide_with_areas = false
    var space := get_viewport().world_3d.direct_space_state if get_viewport() != null and get_viewport().world_3d != null else null
    if space == null:
        return {"ok":false,"message":"Combat targeting is unavailable."}
    var hit: Dictionary = space.intersect_ray(query)
    if hit.is_empty():
        gameplay_changed.emit()
        return {"ok":true,"hit":false,"message":"No target hit."}
    var target: Object = hit.get("collider")
    if target == null or not target is Node or not (target as Node).is_in_group("combatants"):
        return {"ok":true,"hit":false,"message":"No valid combatant was hit."}
    var damage := float(spec.damage)
    if (target as Node).has_method("take_combat_damage"):
        (target as Node).call("take_combat_damage",damage)
    elif (target as Node).has_method("apply_damage"):
        (target as Node).call("apply_damage",damage)
    else:
        return {"ok":false,"message":"Target cannot receive combat damage."}
    combat_hit.emit(target,damage)
    gameplay_changed.emit()
    return {"ok":true,"hit":true,"damage":damage}

func set_dialogue_context(speaker: String, choices: Array[String]) -> void:
    dialogue_context = {"speaker":speaker,"choices":choices.duplicate()}
    gameplay_changed.emit()

func record_city_event(event_id: String, description: String) -> bool:
    if event_id.strip_edges().is_empty() or description.strip_edges().is_empty():
        return false
    for entry in event_history:
        if str(entry.get("id","")) == event_id:
            return false
    event_history.append({"id":event_id,"description":description,"time":Time.get_unix_time_from_system()})
    while event_history.size() > 40:
        event_history.pop_front()
    gameplay_changed.emit()
    return true

func get_save_state() -> Dictionary:
    return {"vehicle_records":vehicle_records.duplicate(true),"aircraft_records":aircraft_records.duplicate(true),
        "active_vehicle_id":active_vehicle_id,"active_aircraft_id":active_aircraft_id,"player_health":player_health,
        "equipped_weapon":equipped_weapon,"weapon_ammunition":weapon_ammunition.duplicate(true),
        "wanted_level":wanted_level,"event_history":event_history.duplicate(true)}

func restore_save_state(data: Dictionary) -> bool:
    if data.is_empty():
        return false
    vehicle_records = _validated_records(data.get("vehicle_records",{}),VEHICLE_PRICES)
    aircraft_records = _validated_records(data.get("aircraft_records",{}),AIRCRAFT_PRICES)
    active_vehicle_id = str(data.get("active_vehicle_id",""))
    if not vehicle_records.has(active_vehicle_id):
        active_vehicle_id = ""
    active_aircraft_id = str(data.get("active_aircraft_id",""))
    if not aircraft_records.has(active_aircraft_id):
        active_aircraft_id = ""
    player_health = clampf(float(data.get("player_health",100.0)),0.0,max_player_health)
    equipped_weapon = str(data.get("equipped_weapon","unarmed"))
    if not WEAPONS.has(equipped_weapon):
        equipped_weapon = "unarmed"
    weapon_ammunition = {"sidearm":0,"carbine":0}
    var ammo: Variant = data.get("weapon_ammunition",{})
    if ammo is Dictionary:
        for key in weapon_ammunition:
            weapon_ammunition[key] = maxi(0,int(ammo.get(key,0)))
    wanted_level = clampi(int(data.get("wanted_level",0)),0,5)
    event_history.clear()
    var history: Variant = data.get("event_history",[])
    if history is Array:
        for entry in history:
            if entry is Dictionary:
                event_history.append(entry.duplicate(true))
    gameplay_changed.emit()
    return true

func _validated_records(value: Variant, catalog: Dictionary) -> Dictionary:
    var result: Dictionary = {}
    if not value is Dictionary:
        return result
    for key in value:
        var id := str(key)
        if not catalog.has(id) or not (value[key] is Dictionary):
            continue
        var record: Dictionary = value[key]
        result[id] = {"id":id,"condition":clampf(float(record.get("condition",100.0)),0.0,100.0),
            "fuel":clampf(float(record.get("fuel",100.0)),0.0,100.0),"stored":bool(record.get("stored",true)),
            "qualified":bool(record.get("qualified",false))}
    return result
