extends SceneTree
## Batch 8 emergency services integration acceptance test.
const MainScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("BATCH 8 EMERGENCY TEST FAILED: " + message)
    quit(1)

func _run() -> void:
    var main := MainScene.instantiate()
    root.add_child(main)
    await process_frame
    await physics_frame
    await process_frame

    var services := get_first_node_in_group("emergency_services")
    if services == null:
        _fail("EmergencyServices is not integrated into the main world.")
        return
    var units: Array = services.call("get_unit_registry")
    if units.size() < 8:
        _fail("Only %d emergency units are registered; expected police, fire and ambulance coverage." % units.size())
        return

    var required_services := ["police", "fire", "medical"]
    for service in required_services:
        if services.call("get_available_unit_count", service) < 1:
            _fail("No available response unit is registered for %s." % service)
            return

    var scenarios := [
        {"type": "police", "location": Vector3(31.0, 0.0, 31.0)},
        {"type": "fire", "location": Vector3(-116.0, 0.0, 124.0)},
        {"type": "medical", "location": Vector3(-384.0, 0.0, -64.0)}
    ]
    var accepted := 0
    for scenario in scenarios:
        var result: Dictionary = services.call("create_incident", str(scenario["type"]), scenario["location"], "Batch 8 automated dispatch acceptance")
        if not bool(result.get("ok", false)):
            _fail("Could not dispatch %s incident: %s" % [str(scenario["type"]), str(result.get("error", "unknown route error"))])
            return
        var incident_id := str(result.get("incident_id", ""))
        var incident: Dictionary = services.call("get_incident", incident_id)
        if incident.is_empty() or str(incident.get("status", "")) != "en_route":
            _fail("Incident registry did not retain the en-route state for %s." % str(scenario["type"]))
            return
        if int(incident.get("route_points", 0)) < 2 or float(incident.get("route_distance_m", 0.0)) <= 0.0:
            _fail("Incident %s has no valid road route." % incident_id)
            return
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id", 0))) as Node3D
        if not is_instance_valid(vehicle) or not vehicle.is_in_group("emergency_vehicles"):
            _fail("Incident %s did not create an emergency response vehicle." % incident_id)
            return
        if not bool(vehicle.get("is_emergency_vehicle")) or not bool(vehicle.get("using_external_model")):
            _fail("Incident %s did not use the shared emergency traffic controller and imported response vehicle model." % incident_id)
            return
        await process_frame
        await physics_frame
        await process_frame
        var arrived: Dictionary = services.call("get_incident", incident_id)
        if str(arrived.get("status", "")) != "on_scene":
            _fail("The nearby %s response did not transition to on_scene." % str(scenario["type"]))
            return
        if not bool(services.call("resolve_incident", incident_id)):
            _fail("Incident %s could not be resolved." % incident_id)
            return
        var resolved: Dictionary = services.call("get_incident", incident_id)
        if str(resolved.get("status", "")) != "resolved":
            _fail("Incident %s did not persist its resolved state." % incident_id)
            return
        accepted += 1

    print("BATCH 8 EMERGENCY ACCEPTANCE PASSED: %d incident types dispatched through the registered road graph, spawned imported response vehicles, reached on_scene and resolved." % accepted)
    quit(0)
