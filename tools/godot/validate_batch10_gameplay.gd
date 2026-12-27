extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("Main scene cannot load.")
        return
    var root := packed.instantiate()
    get_root().add_child(root)
    current_scene = root
    await process_frame
    await process_frame
    var systems := get_root().get_node_or_null("Batch10Gameplay")
    var state := get_root().get_node_or_null("MissionState")
    var phone := get_root().get_node_or_null("PhoneSystem")
    if systems == null or state == null or phone == null:
        _fail("Batch 10 gameplay, mission or phone autoload is missing.")
        return
    var original_cash := int(state.get("cash_balance"))
    var original_state: Dictionary = systems.call("get_save_state")
    var original_gameplay: Dictionary = state.call("get_gameplay_save_state")
    if not systems.call("purchase_business_item","bottled_water",1,"grocery"):
        _fail("A valid grocery purchase did not complete.")
        return
    if int(state.get("inventory").get("bottled_water",0)) < 1:
        _fail("A paid shop purchase did not add the item to inventory.")
        return
    var after_purchase := int(state.get("cash_balance"))
    if systems.call("purchase_business_item","not_a_real_item",1,"grocery") or int(state.get("cash_balance")) != after_purchase:
        _fail("Invalid business item changed the player's cash.")
        return
    state.call("credit_player",12000000,"Batch 10 isolated acceptance funding","test_funding")
    if not systems.call("buy_vehicle","compact"):
        _fail("Catalog vehicle purchase failed.")
        return
    if not systems.call("set_vehicle_stored","compact",false):
        _fail("Owned vehicle could not be moved from storage.")
        return
    if not systems.call("damage_owned_vehicle","compact",35.0):
        _fail("Owned vehicle condition did not accept damage.")
        return
    var damaged: Dictionary = systems.get("vehicle_records")["compact"]
    if float(damaged.get("condition",100.0)) > 66.0:
        _fail("Vehicle condition did not persist damage.")
        return
    if not systems.call("service_owned_vehicle","compact",25.0,10.0):
        _fail("Owned vehicle repair/refuel transaction failed.")
        return
    var serviced: Dictionary = systems.get("vehicle_records")["compact"]
    if float(serviced.get("condition",0.0)) < 89.0 or float(serviced.get("fuel",0.0)) < 99.0:
        _fail("Vehicle service did not restore requested condition and fuel.")
        return
    if not systems.call("buy_aircraft","light_trainer"):
        _fail("Catalog aircraft purchase failed.")
        return
    if systems.call("select_owned_aircraft","light_trainer"):
        _fail("Unqualified pilot was allowed to select an aircraft.")
        return
    if not systems.call("apply_player_damage",27.0,"hostile_npc"):
        _fail("Player damage service failed.")
        return
    if float(systems.get("player_health")) != 73.0 or int(systems.get("wanted_level")) != 1:
        _fail("Player health or wanted response did not update.")
        return
    if not systems.call("purchase_weapon","sidearm",900,24):
        _fail("Offline weapon purchase and ammunition grant failed.")
        return
    if not systems.call("equip_weapon","sidearm") or not systems.call("reload_weapon"):
        _fail("Weapon equip/reload flow failed.")
        return
    if not systems.call("record_city_event","batch10_test_event","Acceptance event"):
        _fail("City event could not be recorded.")
        return
    if systems.call("record_city_event","batch10_test_event","Duplicate event"):
        _fail("Duplicate city event was recorded twice.")
        return
    var saved: Dictionary = systems.call("get_save_state")
    systems.call("restore_save_state",saved)
    if not systems.get("vehicle_records").has("compact") or not systems.get("aircraft_records").has("light_trainer"):
        _fail("Vehicle or aircraft ownership failed save/restore.")
        return
    if float(systems.get("player_health")) != 73.0 or str(systems.get("equipped_weapon")) != "sidearm":
        _fail("Combat state failed save/restore.")
        return
    systems.call("restore_save_state",original_state)
    state.call("restore_gameplay_save_state",original_gameplay)
    state.set("cash_balance",original_cash)
    print("BATCH 10 GAMEPLAY SYSTEMS ACCEPTANCE PASSED: business purchase and inventory; vehicle and aircraft ownership; storage, condition, repair and refuelling; pilot qualification gate; player health and wanted response; weapon purchase, equip and reload; event deduplication; gameplay save/restore.")
    quit(0)

func _fail(reason: String) -> void:
    push_error("BATCH 10 GAMEPLAY ACCEPTANCE FAILED: " + reason)
    quit(1)
