extends SceneTree
## Batch 6 aviation integration and runtime smoke acceptance.
const MainScene = preload("res://scenes/main.tscn")
const Catalog = preload("res://scripts/aircraft_catalog.gd")
const MapData = preload("res://scripts/map_data.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := MainScene.instantiate()
    root.add_child(scene)
    var player_for_stream := scene.get_node_or_null("Player") as Node3D
    if player_for_stream != null:
        player_for_stream.global_position = Vector3(640.0, 1.0, -320.0)
    for _frame in range(12):
        await physics_frame
    var airport := scene.get_node_or_null("MwangazaInternationalAirport")
    if airport == null or not airport.has_method("get_airport_status"):
        _fail("Integrated airport system was not created by the main world.")
        return
    var status: Dictionary = airport.call("get_airport_status")
    if int(status.get("aircraft_count", 0)) < 5:
        _fail("Airport fleet did not spawn the expected parked aircraft.")
        return
    if int(status.get("player_aircraft", 0)) < 3:
        _fail("Airport did not provide at least three cockpit-accessible aircraft.")
        return

    var ids := Catalog.get_profile_ids()
    if ids.size() < 10:
        _fail("Aircraft catalog does not cover the planned aircraft classes.")
        return
    for profile_id in ids:
        var profile := Catalog.get_profile(profile_id)
        var asset_path := str(profile.get("asset", ""))
        if asset_path == "" or not ResourceLoader.exists(asset_path):
            _fail("Aircraft model missing from repository: " + profile_id + " " + asset_path)
            return
        if not FileAccess.file_exists(asset_path + ".import"):
            _fail("Aircraft import sidecar missing: " + asset_path)
            return
        var packed := load(asset_path) as PackedScene
        if packed == null:
            _fail("Aircraft model did not import as PackedScene: " + profile_id)
            return
        var model := packed.instantiate() as Node3D
        if model == null:
            _fail("Aircraft model root is not Node3D: " + profile_id)
            return
        var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
        if bounds.size.length() < 0.1:
            _fail("Aircraft model has invalid geometry bounds: " + profile_id)
            model.free()
            return
        model.free()

    var space := scene.get_world_3d().direct_space_state
    if not _ray_hits_group(space, Vector3(620.0, 5.0, -440.0), "airport_runway"):
        _fail("Runway collision is missing at the registered runway centre.")
        return
    if not _ray_hits_group(space, Vector3(620.0, 5.0, -395.0), "airport_taxiway"):
        _fail("Taxiway collision is missing at Taxiway Bravo.")
        return
    if not _ray_hits_group(space, Vector3(640.0, 5.0, -350.0), "airport_apron"):
        _fail("Passenger apron collision is missing.")
        return
    if not _ray_hits_group(space, Vector3(748.0, 5.0, -290.0), "airport_helipad"):
        _fail("Airport helipad collision is missing.")
        return

    var map := MapData.build()
    var runway_found := false
    var helipad_found := false
    for marker in map.get("landmarks", []):
        if str(marker.get("id", "")) == "mwangaza_airport_runway":
            runway_found = true
        if str(marker.get("id", "")) == "mwangaza_airport_helipad":
            helipad_found = true
    if not runway_found or not helipad_found:
        _fail("Airport runway or helicopter pad is missing from Batch 3 map data.")
        return
    var runway_route_found := false
    for road in map.get("roads", []):
        if str(road.get("id", "")) == "airport_runway_09_27":
            runway_route_found = true
    if not runway_route_found:
        _fail("Runway geometry is not rendered through the shared world map road data.")
        return

    var player := scene.get_node_or_null("Player") as Node3D
    var trainer: Node3D = null
    for aircraft in get_nodes_in_group("playable_aircraft"):
        if str(aircraft.get("profile_id")) == "light_trainer":
            trainer = aircraft as Node3D
            break
    if player == null or trainer == null:
        _fail("Player or cockpit-accessible flight trainer is missing.")
        return
    if not trainer.has_method("enter_cockpit") or not trainer.has_method("exit_cockpit"):
        _fail("Aircraft cockpit entry/exit API is incomplete.")
        return
    if not trainer.call("enter_cockpit", player):
        _fail("Player could not enter the parked flight trainer.")
        return
    var cockpit_camera := trainer.get_node_or_null("CockpitCamera") as Camera3D
    if player.visible or cockpit_camera == null or not cockpit_camera.current:
        _fail("Cockpit entry did not transfer player visibility and camera.")
        return
    trainer.set("engine_running", true)
    trainer.set("throttle", 1.0)
    trainer.set("brake_applied", false)
    for _frame in range(90):
        await physics_frame
    var taxi_velocity: Vector3 = trainer.get("linear_velocity")
    if taxi_velocity.length() < 0.2:
        _fail("Trainer engine thrust did not produce physical taxi movement.")
        return
    trainer.set("throttle", 0.0)
    trainer.set("brake_applied", true)
    trainer.set("linear_velocity", Vector3.ZERO)
    trainer.set("angular_velocity", Vector3.ZERO)
    if not bool(trainer.call("exit_cockpit")):
        _fail("Player could not safely exit the stopped trainer.")
        return
    if not player.visible:
        _fail("Player did not become visible after exiting the trainer.")
        return

    print("AVIATION INTEGRATION TEST PASSED: airport runway, taxiway, apron and helipad collision; %d imported aircraft profiles; %d parked aircraft; cockpit entry/exit; physical trainer taxi thrust; airport map integration." % [ids.size(), int(status.get("aircraft_count", 0))])
    quit(0)

func _ray_hits_group(space: PhysicsDirectSpaceState3D, at: Vector3, group_name: String) -> bool:
    var query := PhysicsRayQueryParameters3D.create(at, at + Vector3(0.0, -8.0, 0.0))
    query.collision_mask = 1
    var hit := space.intersect_ray(query)
    var collider: Object = hit.get("collider")
    return collider is Node and (collider as Node).is_in_group(group_name)

func _fail(message: String) -> void:
    push_error("AVIATION INTEGRATION TEST FAILED: " + message)
    quit(1)
