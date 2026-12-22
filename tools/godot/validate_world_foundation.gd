extends SceneTree
## Headless acceptance smoke test for Batch 1's world registry and streaming.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const MainScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
    call_deferred("_run_tests")

func _fail(message: String) -> void:
    push_error("WORLD FOUNDATION TEST FAILED: " + message)
    quit(1)

func _run_tests() -> void:
    if Layout.get_district_count() != 21:
        _fail("Expected 21 named districts; found %d." % Layout.get_district_count())
        return
    if Layout.get_world_bounds().size != Vector2(1600.0,1600.0):
        _fail("World bounds are not 1.6 km by 1.6 km.")
        return

    var district_ids := {}
    var used_cells := {}
    var referenced_assets := {}
    for district in Layout.get_districts():
        var district_id := str(district.get("id",""))
        if district_id == "" or district_ids.has(district_id):
            _fail("District identifiers must be present and unique.")
            return
        district_ids[district_id] = true
        var grid: Vector2i = district["grid"]
        var cell_key := str(grid)
        if used_cells.has(cell_key):
            _fail("Two districts occupy the same grid cell: " + cell_key)
            return
        used_cells[cell_key] = true
        for category in ["buildings","props"]:
            for asset in district.get(category,[]):
                var path := str(asset.get("path",""))
                if path == "" or not ResourceLoader.exists(path):
                    _fail("District asset path is missing: " + path)
                    return
                referenced_assets[path] = true

    for reserved_cell in Layout.get_reserved_expansion_cells():
        if used_cells.has(str(reserved_cell)):
            _fail("A reserved expansion cell overlaps an active district: " + str(reserved_cell))
            return

    if Layout.get_district_at(Vector3(640.0,0.0,-320.0)).get("id","") != "airport_aviation":
        _fail("Airport district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(-640.0,0.0,320.0)).get("id","") != "rural_settlements_agriculture":
        _fail("Rural district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(320.0,0.0,640.0)).get("id","") != "military_defence":
        _fail("Military district coordinate lookup is incorrect.")
        return
    if Layout.get_district_at(Vector3(0.0,0.0,640.0)).get("id","") != "sports_entertainment":
        _fail("Sports district coordinate lookup is incorrect.")
        return

    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("Existing main scene could not be loaded.")
        return
    var world := packed.instantiate()
    root.add_child(world)
    await process_frame
    await physics_frame

    var player := world.get_node_or_null("Player") as CharacterBody3D
    var streamer := world.get_node_or_null("WorldDistrictStreamer")
    if player == null or streamer == null:
        _fail("Existing player or district streamer is missing.")
        return
    if world.get_node_or_null("Ground/CollisionShape3D") == null:
        _fail("Expanded world ground collision is missing.")
        return
    if int(streamer.call("get_loaded_chunk_count")) < 5:
        _fail("Nearby districts were not streamed around the starting player.")
        return
    if referenced_assets.size() < 30:
        _fail("Expected a substantial imported asset set; found %d references." % referenced_assets.size())
        return

    player.global_position = Vector3(640.0,1.0,-320.0)
    streamer.call("_refresh_chunks")
    await process_frame
    var airport_ids: Array = streamer.call("get_loaded_district_ids")
    if not airport_ids.has("airport_aviation"):
        _fail("Airport district did not load when the player entered its cell.")
        return
    var airport_chunk := streamer.get_node_or_null("District_airport_aviation")
    if airport_chunk == null:
        _fail("Airport streamed chunk node was not created.")
        return
    var airport_colliders := 0
    for child in airport_chunk.get_children():
        if child is StaticBody3D:
            airport_colliders += 1
    if airport_colliders < 4:
        _fail("Airport chunk lacks road/building collision bodies.")
        return

    player.global_position = Vector3(-640.0,1.0,320.0)
    streamer.call("_refresh_chunks")
    await process_frame
    var rural_ids: Array = streamer.call("get_loaded_district_ids")
    if not rural_ids.has("rural_settlements_agriculture"):
        _fail("Rural district did not load when the player entered its cell.")
        return
    if rural_ids.has("airport_aviation"):
        _fail("Distant airport chunk was not unloaded after travelling to the rural belt.")
        return
    if int(streamer.call("get_loaded_chunk_count")) > 9:
        _fail("Streaming exceeded the 3-by-3 active chunk budget.")
        return

    print("WORLD FOUNDATION TEST PASSED: 21 districts, %d asset references, 1.6 km bounds, core connectors, airport/rural load-unload, and collision bodies." % referenced_assets.size())
    world.queue_free()
    await process_frame
    quit(0)
